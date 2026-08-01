import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;

/// Archives removed students (profile + memorization history) for later
/// recognition and branch headcount tracking.
class StudentArchiveService {
  static firestore.FirebaseFirestore get _db => firestore.FirebaseFirestore.instance;

  static bool _isValid(String value) =>
      value.trim().isNotEmpty && !value.trim().contains('/');

  static firestore.CollectionReference<Map<String, dynamic>> _archiveCol(
    String branch,
  ) {
    return _db
        .collection('branches')
        .doc(branch.trim())
        .collection('archived_students');
  }

  static firestore.CollectionReference<Map<String, dynamic>> _historyCol(
    String branch,
  ) {
    return _db
        .collection('branches')
        .doc(branch.trim())
        .collection('student_count_history');
  }

  /// Archives one live student (info + parts/pages + recap + attendance),
  /// records a branch count snapshot, then deletes live Firestore data
  /// (including subcollections) and RTDB homeworks.
  ///
  /// Returns the archive document id, or throws on failure.
  static Future<String> archiveAndDeleteStudent({
    required String branch,
    required String section,
    required firestore.DocumentReference<Map<String, dynamic>> studentRef,
    required Map<String, dynamic> studentData,
    String? teacherName,
    String removedByRole = 'staff',
    String? removedByName,
    String reason = 'student_remove',
    String? requestId,
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    if (!_isValid(normalizedBranch)) {
      throw ArgumentError('اسم الفرع مطلوب');
    }
    if (!_isValid(normalizedSection)) {
      throw ArgumentError('اسم الحلقة مطلوب');
    }

    final originalId = studentRef.id;
    final name = studentData['name']?.toString().trim() ?? '';
    final phone = studentData['phone']?.toString().trim() ?? '';
    final gender = studentData['gender']?.toString().trim() ?? '';
    final birthday = studentData['birthday']?.toString().trim() ?? '';

    final archiveRef = _archiveCol(normalizedBranch).doc();
    await archiveRef.set({
      'name': name,
      'phone': phone,
      'gender': gender,
      'birthday': birthday,
      'originalStudentId': originalId,
      'section': normalizedSection,
      'teacherName': teacherName?.trim() ?? '',
      'branch': normalizedBranch,
      'removedAt': firestore.FieldValue.serverTimestamp(),
      'removedByRole': removedByRole,
      if (removedByName != null && removedByName.trim().isNotEmpty)
        'removedByName': removedByName.trim(),
      'reason': reason,
      if (requestId != null && requestId.trim().isNotEmpty)
        'requestId': requestId.trim(),
      'nameKey': name.toLowerCase(),
      'phoneKey': phone.replaceAll(RegExp(r'\s+'), ''),
    });

    await _copyStudentSubcollection(
      sourceParent: studentRef,
      destParent: archiveRef,
      subcollection: 'parts',
      nestedSubcollection: 'pages',
    );
    await _copyStudentSubcollection(
      sourceParent: studentRef,
      destParent: archiveRef,
      subcollection: 'recap',
    );
    await _copyStudentSubcollection(
      sourceParent: studentRef,
      destParent: archiveRef,
      subcollection: 'attendance',
    );

    // Clean live student data.
    await _deleteStudentSubcollection(
      parent: studentRef,
      subcollection: 'parts',
      nestedSubcollection: 'pages',
    );
    await _deleteStudentSubcollection(
      parent: studentRef,
      subcollection: 'recap',
    );
    await _deleteStudentSubcollection(
      parent: studentRef,
      subcollection: 'attendance',
    );
    await studentRef.delete();

    try {
      await _deleteStudentHomeworks(
        branch: normalizedBranch,
        section: normalizedSection,
        studentDocId: originalId,
        studentName: name,
      );
    } catch (_) {}

    try {
      await _recordCountSnapshot(
        branch: normalizedBranch,
        delta: -1,
        reason: reason,
        section: normalizedSection,
        archivedStudentIds: [archiveRef.id],
      );
    } catch (_) {}

    return archiveRef.id;
  }

  /// Archives every student in a section, then returns how many were archived.
  static Future<int> archiveAllStudentsInSection({
    required String branch,
    required String section,
    String? teacherName,
    String removedByRole = 'supervisor',
    String? removedByName,
    String reason = 'section_delete',
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    if (!_isValid(normalizedBranch) || !_isValid(normalizedSection)) {
      throw ArgumentError('الفرع والحلقة مطلوبان');
    }

    final studentsSnap = await _db
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(normalizedSection)
        .collection('students')
        .get();

    if (studentsSnap.docs.isEmpty) return 0;

    final archivedIds = <String>[];
    for (final doc in studentsSnap.docs) {
      final id = await archiveAndDeleteStudent(
        branch: normalizedBranch,
        section: normalizedSection,
        studentRef: doc.reference,
        studentData: doc.data(),
        teacherName: teacherName,
        removedByRole: removedByRole,
        removedByName: removedByName,
        reason: reason,
      );
      archivedIds.add(id);
    }

    // archiveAndDeleteStudent already wrote -1 per student; for section bulk
    // we still have accurate incremental history. No extra snapshot needed.
    return archivedIds.length;
  }

  /// Finds archived students that likely match a returning person.
  static Future<List<Map<String, dynamic>>> findArchivedMatches({
    required String branch,
    String? name,
    String? phone,
    String? birthday,
    int limit = 10,
  }) async {
    final normalizedBranch = branch.trim();
    if (!_isValid(normalizedBranch)) return [];

    final nameKey = name?.trim().toLowerCase() ?? '';
    final phoneKey = (phone ?? '').replaceAll(RegExp(r'\s+'), '');
    final birthdayKey = birthday?.trim() ?? '';

    final results = <Map<String, dynamic>>[];
    final seen = <String>{};

    Future<void> addFromQuery(
      firestore.Query<Map<String, dynamic>> query,
    ) async {
      final snap = await query.limit(limit).get();
      for (final doc in snap.docs) {
        if (!seen.add(doc.id)) continue;
        results.add({'id': doc.id, ...doc.data()});
      }
    }

    if (phoneKey.isNotEmpty) {
      await addFromQuery(
        _archiveCol(normalizedBranch).where('phoneKey', isEqualTo: phoneKey),
      );
    }
    if (nameKey.isNotEmpty) {
      await addFromQuery(
        _archiveCol(normalizedBranch).where('nameKey', isEqualTo: nameKey),
      );
    }

    if (birthdayKey.isNotEmpty) {
      results.sort((a, b) {
        final aMatch = (a['birthday']?.toString().trim() ?? '') == birthdayKey;
        final bMatch = (b['birthday']?.toString().trim() ?? '') == birthdayKey;
        if (aMatch == bMatch) return 0;
        return aMatch ? -1 : 1;
      });
    }

    return results.take(limit).toList();
  }

  static Future<int> countLiveStudentsInBranch(String branch) async {
    final normalizedBranch = branch.trim();
    if (!_isValid(normalizedBranch)) return 0;
    try {
      final sections = await _db
          .collection('branches')
          .doc(normalizedBranch)
          .collection('sections')
          .get();
      if (sections.docs.isEmpty) return 0;
      final counts = await Future.wait(
        sections.docs.map(
          (section) => section.reference.collection('students').count().get(),
        ),
      );
      return counts.fold<int>(0, (sum, snap) => sum + (snap.count ?? 0));
    } catch (_) {
      return 0;
    }
  }

  static Future<void> _recordCountSnapshot({
    required String branch,
    required int delta,
    required String reason,
    required String section,
    required List<String> archivedStudentIds,
  }) async {
    final count = await countLiveStudentsInBranch(branch);
    await _historyCol(branch).add({
      'at': firestore.FieldValue.serverTimestamp(),
      'count': count,
      'delta': delta,
      'reason': reason,
      'section': section,
      'archivedStudentIds': archivedStudentIds,
    });
  }

  static Future<void> _deleteStudentHomeworks({
    required String branch,
    required String section,
    required String studentDocId,
    required String studentName,
  }) async {
    final dbRef = realtimedatabase.FirebaseDatabase.instance.ref();
    final byId = dbRef
        .child('homeworks')
        .child('branches')
        .child(branch)
        .child('sections')
        .child(section)
        .child('students')
        .child(studentDocId);
    await byId.remove();

    if (studentName.trim().isNotEmpty) {
      // Legacy path sometimes keyed by name under the student id node.
      try {
        await byId.child(studentName.trim()).remove();
      } catch (_) {}
    }
  }

  static Future<void> _copyStudentSubcollection({
    required firestore.DocumentReference sourceParent,
    required firestore.DocumentReference destParent,
    required String subcollection,
    String? nestedSubcollection,
  }) async {
    final snapshot = await sourceParent.collection(subcollection).get();
    if (snapshot.docs.isEmpty) return;

    var batch = _db.batch();
    var ops = 0;

    Future<void> commitIfNeeded({bool force = false}) async {
      if (ops == 0) return;
      if (!force && ops < 400) return;
      await batch.commit();
      batch = _db.batch();
      ops = 0;
    }

    for (final doc in snapshot.docs) {
      final destDoc = destParent.collection(subcollection).doc(doc.id);
      batch.set(destDoc, doc.data());
      ops++;
      await commitIfNeeded();

      if (nestedSubcollection == null) continue;

      final nestedSnap =
          await doc.reference.collection(nestedSubcollection).get();
      for (final nested in nestedSnap.docs) {
        batch.set(
          destDoc.collection(nestedSubcollection).doc(nested.id),
          nested.data(),
        );
        ops++;
        await commitIfNeeded();
      }
    }

    await commitIfNeeded(force: true);
  }

  static Future<void> _deleteStudentSubcollection({
    required firestore.DocumentReference parent,
    required String subcollection,
    String? nestedSubcollection,
  }) async {
    final snapshot = await parent.collection(subcollection).get();
    if (snapshot.docs.isEmpty) return;

    var batch = _db.batch();
    var ops = 0;

    Future<void> commitIfNeeded({bool force = false}) async {
      if (ops == 0) return;
      if (!force && ops < 400) return;
      await batch.commit();
      batch = _db.batch();
      ops = 0;
    }

    for (final doc in snapshot.docs) {
      if (nestedSubcollection != null) {
        final nestedSnap =
            await doc.reference.collection(nestedSubcollection).get();
        for (final nested in nestedSnap.docs) {
          batch.delete(nested.reference);
          ops++;
          await commitIfNeeded();
        }
      }
      batch.delete(doc.reference);
      ops++;
      await commitIfNeeded();
    }

    await commitIfNeeded(force: true);
  }
}
