import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import 'package:flutter/material.dart' show Color, IconData, Icons;

import 'student_archive_service.dart';

class StudentRequestService {
  static bool _isValidPathSegment(String value) => value.trim().isNotEmpty;

  static String _requireBranch(String branch) {
    final trimmed = branch.trim();
    if (!_isValidPathSegment(trimmed)) {
      throw ArgumentError('Branch name is required');
    }
    return trimmed;
  }

  static DateTime? _requestDate(dynamic value) {
    if (value is firestore.Timestamp) return value.toDate();
    return null;
  }

  static firestore.CollectionReference _requestsRef(String branch) {
    return firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(_requireBranch(branch))
        .collection('student_requests');
  }

  static Future<bool> _hasDuplicatePendingEdit({
    required String branch,
    required String studentDocId,
  }) async {
    final snapshot = await _requestsRef(branch)
        .where('status', isEqualTo: 'pending')
        .where('requestType', isEqualTo: 'edit')
        .where('studentDocId', isEqualTo: studentDocId)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }

  static Future<bool> _hasDuplicatePending({
    required String branch,
    required String requestType,
    required String studentName,
    required String section,
  }) async {
    final snapshot = await _requestsRef(branch)
        .where('status', isEqualTo: 'pending')
        .where('requestType', isEqualTo: requestType)
        .where('studentName', isEqualTo: studentName)
        .where('section', isEqualTo: section)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }

  static Future<String?> submitAddRequest({
    required String branch,
    required String section,
    required String teacherName,
    required String studentName,
    required String phone,
    required String birthday,
    required String gender,
  }) async {
    if (!_isValidPathSegment(branch)) return 'اسم الفرع مطلوب';
    if (!_isValidPathSegment(section)) return 'اسم الحلقة مطلوب';
    if (studentName.trim().isEmpty) return 'الاسم مطلوب للطالب';
    if (birthday.trim().isEmpty) return 'تاريخ الميلاد مطلوب للطالب';
    if (phone.trim().isEmpty) return 'رقم الهاتف مطلوب للطالب';

    final exists = await studentExistsInSection(
      branch: branch,
      section: section,
      studentName: studentName.trim(),
    );
    if (exists) return 'الطالب باسم $studentName موجود بالفعل.';

    final duplicate = await _hasDuplicatePending(
      branch: branch,
      requestType: 'add',
      studentName: studentName.trim(),
      section: section,
    );
    if (duplicate) return 'يوجد طلب إضافة معلّق لهذا الطالب.';

    await _requestsRef(branch).add({
      'requestType': 'add',
      'status': 'pending',
      'branch': branch,
      'section': section,
      'teacherName': teacherName,
      'studentName': studentName.trim(),
      'phone': phone.trim(),
      'birthday': birthday.trim(),
      'gender': gender,
      'requestedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Future<String?> submitRemoveRequest({
    required String branch,
    required String section,
    required String teacherName,
    required String studentName,
    String? studentDocId,
  }) async {
    if (studentName.trim().isEmpty) return 'اسم الطالب مطلوب';

    final duplicate = await _hasDuplicatePending(
      branch: branch,
      requestType: 'remove',
      studentName: studentName.trim(),
      section: section,
    );
    if (duplicate) return 'يوجد طلب حذف معلّق لهذا الطالب.';

    await _requestsRef(branch).add({
      'requestType': 'remove',
      'status': 'pending',
      'branch': branch,
      'section': section,
      'teacherName': teacherName,
      'studentName': studentName.trim(),
      'studentDocId': studentDocId ?? '',
      'requestedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Future<String?> submitEditRequest({
    required String branch,
    required String section,
    required String teacherName,
    required String studentDocId,
    required String oldName,
    required String newName,
    required String oldPhone,
    required String newPhone,
    required String oldBirthday,
    required String newBirthday,
    required String oldGender,
    required String newGender,
  }) async {
    if (studentDocId.trim().isEmpty) return 'معرّف الطالب مطلوب';
    if (newName.trim().isEmpty) return 'الاسم مطلوب للطالب';
    if (newBirthday.trim().isEmpty) return 'تاريخ الميلاد مطلوب للطالب';
    if (newPhone.trim().isEmpty) return 'رقم الهاتف مطلوب للطالب';

    final unchanged = oldName.trim() == newName.trim() &&
        oldPhone.trim() == newPhone.trim() &&
        oldBirthday.trim() == newBirthday.trim() &&
        oldGender == newGender;
    if (unchanged) return 'لم يتم تغيير أي بيانات';

    if (newName.trim() != oldName.trim()) {
      final exists = await studentExistsInSection(
        branch: branch,
        section: section,
        studentName: newName.trim(),
      );
      if (exists) return 'الطالب باسم $newName موجود بالفعل.';
    }

    final duplicate = await _hasDuplicatePendingEdit(
      branch: branch,
      studentDocId: studentDocId,
    );
    if (duplicate) return 'يوجد طلب تعديل معلّق لهذا الطالب.';

    await _requestsRef(branch).add({
      'requestType': 'edit',
      'status': 'pending',
      'branch': branch,
      'section': section,
      'teacherName': teacherName,
      'studentDocId': studentDocId,
      'studentName': oldName.trim(),
      'oldName': oldName.trim(),
      'newName': newName.trim(),
      'oldPhone': oldPhone.trim(),
      'newPhone': newPhone.trim(),
      'oldBirthday': oldBirthday.trim(),
      'newBirthday': newBirthday.trim(),
      'oldGender': oldGender,
      'newGender': newGender,
      'requestedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Future<List<Map<String, dynamic>>> fetchTeacherRequests({
    required String branch,
    required String teacherName,
  }) async {
    final snapshot = await _requestsRef(branch)
        .where('teacherName', isEqualTo: teacherName)
        .limit(25)
        .get();

    final requests = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'id': doc.id,
        ...data,
      };
    }).toList();

    requests.sort((a, b) {
      final aPending = a['status'] == 'pending';
      final bPending = b['status'] == 'pending';
      if (aPending != bPending) return aPending ? -1 : 1;

      final aDate = _requestDate(a['requestedAt']);
      final bDate = _requestDate(b['requestedAt']);
      if (aDate == null || bDate == null) return 0;
      return bDate.compareTo(aDate);
    });

    return requests.take(20).toList();
  }

  static int pendingCount(List<Map<String, dynamic>> requests) {
    return requests.where((r) => r['status'] == 'pending').length;
  }

  static int completedCount(List<Map<String, dynamic>> requests) {
    return requests
        .where((r) => r['status'] == 'approved' || r['status'] == 'rejected')
        .length;
  }

  static Future<String?> cancelRequest({
    required String branch,
    required String requestId,
    required String teacherName,
  }) async {
    final docRef = _requestsRef(branch).doc(requestId);
    final doc = await docRef.get();
    if (!doc.exists) return 'الطلب غير موجود';

    final data = doc.data() as Map<String, dynamic>;
    if (data['teacherName']?.toString() != teacherName) {
      return 'غير مصرح بهذا الإجراء';
    }
    if (data['status'] != 'pending') {
      return 'لا يمكن إلغاء طلب تمت معالجته';
    }

    await docRef.delete();
    return null;
  }

  static Future<String?> deleteRequest({
    required String branch,
    required String requestId,
    required String teacherName,
  }) async {
    final docRef = _requestsRef(branch).doc(requestId);
    final doc = await docRef.get();
    if (!doc.exists) return 'الطلب غير موجود';

    final data = doc.data() as Map<String, dynamic>;
    if (data['teacherName']?.toString() != teacherName) {
      return 'غير مصرح بهذا الإجراء';
    }

    final status = data['status']?.toString() ?? '';
    if (status == 'pending') {
      return 'استخدم إلغاء الطلب للطلبات المعلّقة';
    }

    await docRef.delete();
    return null;
  }

  static Future<int> clearCompletedRequests({
    required String branch,
    required String teacherName,
  }) async {
    final snapshot = await _requestsRef(branch)
        .where('teacherName', isEqualTo: teacherName)
        .where('status', whereIn: ['approved', 'rejected'])
        .limit(200)
        .get();

    final batch = firestore.FirebaseFirestore.instance.batch();
    var deleted = 0;

    for (final doc in snapshot.docs) {
      final status = (doc.data() as Map<String, dynamic>)['status']?.toString();
      if (status == 'approved' || status == 'rejected') {
        batch.delete(doc.reference);
        deleted++;
      }
    }

    if (deleted > 0) {
      await batch.commit();
    }
    return deleted;
  }

  static final Map<String, Stream<List<Map<String, dynamic>>>> _pendingStreams =
      {};
  static final Map<String, List<Map<String, dynamic>>> _lastPendingRequests = {};

  static List<Map<String, dynamic>> _mapPendingRequestSnapshot(
    firestore.QuerySnapshot<Object?> snapshot,
  ) {
    final requests = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'id': doc.id,
        ...data,
      };
    }).toList();
    requests.sort((a, b) {
      final aDate = _requestDate(a['requestedAt']);
      final bDate = _requestDate(b['requestedAt']);
      if (aDate == null || bDate == null) return 0;
      return bDate.compareTo(aDate);
    });
    return requests;
  }

  static Stream<List<Map<String, dynamic>>> _createPendingRequestsStream(
    String branch,
  ) {
    final controller = StreamController<List<Map<String, dynamic>>>.broadcast();
    _lastPendingRequests[branch] = const [];

    final subscription = _requestsRef(branch)
        .where('status', isEqualTo: 'pending')
        .limit(50)
        .snapshots()
        .map(_mapPendingRequestSnapshot)
        .listen(
          (requests) {
            _lastPendingRequests[branch] = requests;
            if (!controller.isClosed) controller.add(requests);
          },
          onError: (error, stackTrace) {
            _pendingStreams.remove(branch);
            if (!controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );

    controller.onCancel = () {
      if (!controller.hasListener) {
        subscription.cancel();
        _pendingStreams.remove(branch);
      }
    };

    return controller.stream;
  }

  /// Replays the last snapshot to every new listener (broadcast alone does not).
  static Stream<List<Map<String, dynamic>>> _replayPendingRequestsStream(
    String branch,
    Stream<List<Map<String, dynamic>>> shared,
  ) {
    return Stream<List<Map<String, dynamic>>>.multi((multi) {
      multi.add(
        List<Map<String, dynamic>>.from(
          _lastPendingRequests[branch] ?? const [],
        ),
      );
      final sub = shared.listen(
        multi.add,
        onError: multi.addError,
      );
      multi.onCancel = sub.cancel;
    });
  }

  static Stream<List<Map<String, dynamic>>> watchPendingRequests(String branch) {
    final trimmed = branch.trim();
    if (!_isValidPathSegment(trimmed)) {
      return Stream.value(const <Map<String, dynamic>>[]);
    }
    final shared = _pendingStreams.putIfAbsent(
      trimmed,
      () => _createPendingRequestsStream(trimmed),
    );
    return _replayPendingRequestsStream(trimmed, shared);
  }

  static Future<List<Map<String, dynamic>>> fetchPendingRequests(
    String branch,
  ) async {
    final trimmed = branch.trim();
    if (!_isValidPathSegment(trimmed)) return const [];

    final snapshot = await _requestsRef(trimmed)
        .where('status', isEqualTo: 'pending')
        .limit(50)
        .get();
    final requests = _mapPendingRequestSnapshot(snapshot);
    _lastPendingRequests[trimmed] = requests;
    return requests;
  }

  static Stream<List<Map<String, dynamic>>> watchTeacherRequests({
    required String branch,
    required String teacherName,
  }) {
    return _requestsRef(branch)
        .where('teacherName', isEqualTo: teacherName)
        .orderBy('requestedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          final requests = snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              'id': doc.id,
              ...data,
            };
          }).toList();
          requests.sort((a, b) {
            final aDate = _requestDate(a['requestedAt']);
            final bDate = _requestDate(b['requestedAt']);
            if (aDate == null || bDate == null) return 0;
            return bDate.compareTo(aDate);
          });
          return requests.take(20).toList();
        });
  }

  static Future<bool> studentExistsInSection({
    required String branch,
    required String section,
    required String studentName,
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    if (!_isValidPathSegment(normalizedBranch) ||
        !_isValidPathSegment(normalizedSection)) {
      return false;
    }

    final snapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(normalizedSection)
        .collection('students')
        .where('name', isEqualTo: studentName)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  static Future<String?> addStudentDirect({
    required String branch,
    required String section,
    required String name,
    required String phone,
    required String birthday,
    required String gender,
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    if (!_isValidPathSegment(normalizedBranch)) {
      return 'اسم الفرع مطلوب';
    }
    if (!_isValidPathSegment(normalizedSection)) {
      return 'اسم الحلقة مطلوب';
    }

    final exists = await studentExistsInSection(
      branch: normalizedBranch,
      section: normalizedSection,
      studentName: name,
    );
    if (exists) return 'الطالب باسم $name موجود بالفعل.';

    await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(normalizedSection)
        .collection('students')
        .add({
      'name': name,
      'phone': phone,
      'gender': gender,
      'password': name,
      'birthday': birthday,
    });
    return null;
  }

  static Future<String?> removeStudentDirect({
    required String branch,
    required String section,
    required String studentName,
    String? studentDocId,
    String? teacherName,
    String removedByRole = 'staff',
    String? removedByName,
    String reason = 'student_remove',
    String? requestId,
  }) async {
    final normalizedBranch = branch.trim();
    final normalizedSection = section.trim();
    final name = studentName.trim();

    if (!_isValidPathSegment(normalizedBranch)) return 'اسم الفرع مطلوب';
    if (!_isValidPathSegment(normalizedSection)) return 'اسم الحلقة مطلوب';
    if (name.isEmpty) return 'اسم الطالب مطلوب';

    final studentsRef = firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(normalizedSection)
        .collection('students');

    Future<String?> archiveOne(
      firestore.DocumentSnapshot<Map<String, dynamic>> doc,
    ) async {
      try {
        await StudentArchiveService.archiveAndDeleteStudent(
          branch: normalizedBranch,
          section: normalizedSection,
          studentRef: doc.reference,
          studentData: doc.data() ?? {},
          teacherName: teacherName,
          removedByRole: removedByRole,
          removedByName: removedByName,
          reason: reason,
          requestId: requestId,
        );
        return null;
      } catch (e) {
        return 'تعذّر أرشفة/حذف الطالب: $e';
      }
    }

    final id = studentDocId?.trim() ?? '';
    if (id.isNotEmpty) {
      final doc = await studentsRef.doc(id).get();
      if (!doc.exists) return 'لم يتم العثور على الطالب "$name".';
      return archiveOne(doc);
    }

    final snapshot =
        await studentsRef.where('name', isEqualTo: name).get();

    if (snapshot.docs.isEmpty) {
      return 'لم يتم العثور على الطالب "$name".';
    }

    for (final studentDoc in snapshot.docs) {
      final error = await archiveOne(studentDoc);
      if (error != null) return error;
    }
    return null;
  }

  /// Moves a student to another section with all Firestore subcollections
  /// (parts/pages, recap, attendance) and Realtime Database homeworks.
  /// Preserves the same student document ID.
  static Future<String?> moveStudentDirect({
    required String branch,
    required String fromSection,
    required String toSection,
    required String studentDocId,
    required String studentName,
  }) async {
    final normalizedBranch = branch.trim();
    final sourceSection = fromSection.trim();
    final destSection = toSection.trim();
    final docId = studentDocId.trim();
    final name = studentName.trim();

    if (!_isValidPathSegment(normalizedBranch)) return 'اسم الفرع مطلوب';
    if (!_isValidPathSegment(sourceSection)) return 'الحلقة الحالية مطلوبة';
    if (!_isValidPathSegment(destSection)) return 'الحلقة الجديدة مطلوبة';
    if (!_isValidPathSegment(docId)) return 'معرّف الطالب مطلوب';
    if (sourceSection == destSection) {
      return 'الطالب موجود أصلاً في هذه الحلقة';
    }

    final firestoreDb = firestore.FirebaseFirestore.instance;
    final sourceRef = firestoreDb
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(sourceSection)
        .collection('students')
        .doc(docId);
    final destRef = firestoreDb
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(destSection)
        .collection('students')
        .doc(docId);

    final sourceDoc = await sourceRef.get();
    if (!sourceDoc.exists) {
      return 'لم يتم العثور على الطالب "$name".';
    }

    final destSectionDoc = await firestoreDb
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(destSection)
        .get();
    if (!destSectionDoc.exists) {
      return 'الحلقة "$destSection" غير موجودة';
    }

    final destExists = await destRef.get();
    if (destExists.exists) {
      return 'يوجد طالب بنفس المعرّف في الحلقة الجديدة';
    }

    final resolvedName =
        (sourceDoc.data()?['name']?.toString().trim().isNotEmpty == true)
            ? sourceDoc.data()!['name'].toString().trim()
            : name;
    if (resolvedName.isEmpty) return 'اسم الطالب مطلوب';

    final nameCollision = await studentExistsInSection(
      branch: normalizedBranch,
      section: destSection,
      studentName: resolvedName,
    );
    if (nameCollision) {
      return 'الطالب باسم $resolvedName موجود بالفعل في الحلقة الجديدة';
    }

    try {
      await destRef.set(Map<String, dynamic>.from(sourceDoc.data() ?? {}));

      await _copyStudentSubcollection(
        sourceParent: sourceRef,
        destParent: destRef,
        subcollection: 'parts',
        nestedSubcollection: 'pages',
      );
      await _copyStudentSubcollection(
        sourceParent: sourceRef,
        destParent: destRef,
        subcollection: 'recap',
      );
      await _copyStudentSubcollection(
        sourceParent: sourceRef,
        destParent: destRef,
        subcollection: 'attendance',
      );

      await _moveStudentHomeworks(
        branch: normalizedBranch,
        fromSection: sourceSection,
        toSection: destSection,
        studentDocId: docId,
        studentName: resolvedName,
      );

      await _deleteStudentSubcollection(
        parent: sourceRef,
        subcollection: 'parts',
        nestedSubcollection: 'pages',
      );
      await _deleteStudentSubcollection(
        parent: sourceRef,
        subcollection: 'recap',
      );
      await _deleteStudentSubcollection(
        parent: sourceRef,
        subcollection: 'attendance',
      );
      await sourceRef.delete();
      return null;
    } catch (e) {
      // Best-effort rollback of destination if copy failed mid-way.
      try {
        await _deleteStudentSubcollection(
          parent: destRef,
          subcollection: 'parts',
          nestedSubcollection: 'pages',
        );
        await _deleteStudentSubcollection(
          parent: destRef,
          subcollection: 'recap',
        );
        await _deleteStudentSubcollection(
          parent: destRef,
          subcollection: 'attendance',
        );
        final destCheck = await destRef.get();
        if (destCheck.exists) await destRef.delete();
      } catch (_) {}
      return 'تعذّر نقل الطالب: $e';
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

    var batch = firestore.FirebaseFirestore.instance.batch();
    var ops = 0;

    Future<void> commitIfNeeded({bool force = false}) async {
      if (ops == 0) return;
      if (!force && ops < 400) return;
      await batch.commit();
      batch = firestore.FirebaseFirestore.instance.batch();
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

    var batch = firestore.FirebaseFirestore.instance.batch();
    var ops = 0;

    Future<void> commitIfNeeded({bool force = false}) async {
      if (ops == 0) return;
      if (!force && ops < 400) return;
      await batch.commit();
      batch = firestore.FirebaseFirestore.instance.batch();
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

  static Future<void> _moveStudentHomeworks({
    required String branch,
    required String fromSection,
    required String toSection,
    required String studentDocId,
    required String studentName,
  }) async {
    final dbRef = realtimedatabase.FirebaseDatabase.instance.ref();
    final sourceRef = dbRef
        .child('homeworks')
        .child('branches')
        .child(branch)
        .child('sections')
        .child(fromSection)
        .child('students')
        .child(studentDocId)
        .child(studentName);
    final destRef = dbRef
        .child('homeworks')
        .child('branches')
        .child(branch)
        .child('sections')
        .child(toSection)
        .child('students')
        .child(studentDocId)
        .child(studentName);

    final snapshot = await sourceRef.get();
    if (!snapshot.exists) return;

    await destRef.set(snapshot.value);
    await sourceRef.remove();
  }

  static Future<String?> editStudentDirect({
    required String branch,
    required String section,
    required String studentDocId,
    required String oldName,
    required String newName,
    required String phone,
    required String birthday,
    required String gender,
  }) async {
    if (studentDocId.isEmpty) {
      return 'معرّف الطالب مطلوب';
    }

    final docRef = firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('students')
        .doc(studentDocId);

    final doc = await docRef.get();
    if (!doc.exists) {
      return 'لم يتم العثور على الطالب "$oldName".';
    }

    if (newName.trim() != oldName.trim()) {
      final exists = await studentExistsInSection(
        branch: branch,
        section: section,
        studentName: newName.trim(),
      );
      if (exists) return 'الطالب باسم $newName موجود بالفعل.';
    }

    final updates = <String, dynamic>{
      'phone': phone.trim(),
      'birthday': birthday.trim(),
      'gender': gender,
    };

    if (newName.trim() != oldName.trim()) {
      updates['name'] = newName.trim();
      updates['password'] = newName.trim();
    }

    await docRef.update(updates);
    return null;
  }

  static Future<void> approveRequest({
    required String branch,
    required String requestId,
    required String supervisorName,
  }) async {
    final docRef = _requestsRef(branch).doc(requestId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('الطلب غير موجود');

    final data = doc.data() as Map<String, dynamic>;
    if (data['status'] != 'pending') throw Exception('تمت معالجة هذا الطلب مسبقاً');

    final requestType = data['requestType']?.toString() ?? '';
    final section = data['section']?.toString().trim() ?? '';
    final studentName = data['studentName']?.toString().trim() ?? '';
    if (section.isEmpty) {
      throw Exception('الحلقة غير محددة في الطلب');
    }
    if (studentName.isEmpty) {
      throw Exception('اسم الطالب غير محدد في الطلب');
    }

    if (requestType == 'add') {
      final error = await addStudentDirect(
        branch: branch,
        section: section,
        name: studentName,
        phone: data['phone']?.toString() ?? '',
        birthday: data['birthday']?.toString() ?? '',
        gender: data['gender']?.toString() ?? 'ذكر',
      );
      if (error != null) throw Exception(error);
    } else if (requestType == 'remove') {
      final error = await removeStudentDirect(
        branch: branch,
        section: section,
        studentName: studentName,
        studentDocId: data['studentDocId']?.toString(),
        teacherName: data['teacherName']?.toString(),
        removedByRole: 'supervisor',
        removedByName: supervisorName,
        reason: 'remove_request',
        requestId: requestId,
      );
      if (error != null) throw Exception(error);
    } else if (requestType == 'edit') {
      final error = await editStudentDirect(
        branch: branch,
        section: section,
        studentDocId: data['studentDocId']?.toString() ?? '',
        oldName: data['oldName']?.toString() ?? studentName,
        newName: data['newName']?.toString() ?? studentName,
        phone: data['newPhone']?.toString() ?? '',
        birthday: data['newBirthday']?.toString() ?? '',
        gender: data['newGender']?.toString() ?? 'ذكر',
      );
      if (error != null) throw Exception(error);
    } else {
      throw Exception('نوع الطلب غير معروف');
    }

    await _deleteRequestAfterApproval(docRef);
  }

  static Future<void> _deleteRequestAfterApproval(
    firestore.DocumentReference docRef,
  ) async {
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await docRef.delete();
        return;
      } catch (e) {
        lastError = e;
        await Future<void>.delayed(Duration(milliseconds: 300 * (attempt + 1)));
      }
    }
    throw Exception('تم تنفيذ الطلب لكن تعذر حذفه من قائمة الطلبات: $lastError');
  }

  static Future<void> rejectRequest({
    required String branch,
    required String requestId,
    required String supervisorName,
    String? reason,
  }) async {
    final docRef = _requestsRef(branch).doc(requestId);
    final doc = await docRef.get();
    if (!doc.exists) throw Exception('الطلب غير موجود');

    final data = doc.data() as Map<String, dynamic>;
    if (data['status'] != 'pending') {
      throw Exception('تمت معالجة هذا الطلب مسبقاً');
    }

    await docRef.update({
      'status': 'rejected',
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
      'reviewedBy': supervisorName,
      'rejectionReason': reason ?? '',
    });
  }

  static String requestTypeLabel(String type) {
    switch (type) {
      case 'add':
        return 'إضافة طالب';
      case 'remove':
        return 'حذف طالب';
      case 'edit':
        return 'تعديل طالب';
      default:
        return type;
    }
  }

  static IconData requestTypeIcon(String type) {
    switch (type) {
      case 'add':
        return Icons.person_add;
      case 'remove':
        return Icons.person_remove;
      case 'edit':
        return Icons.edit;
      default:
        return Icons.help_outline;
    }
  }

  static Color requestTypeColor(String type) {
    switch (type) {
      case 'add':
        return const Color(0xFF4CAF50);
      case 'remove':
        return const Color(0xFFF44336);
      case 'edit':
        return const Color(0xFF2196F3);
      default:
        return const Color(0xFF757575);
    }
  }

  static String statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'بانتظار الموافقة';
      case 'approved':
        return 'تمت الموافقة';
      case 'rejected':
        return 'مرفوض';
      default:
        return status;
    }
  }

  static Color statusColor(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFFF9800);
      case 'approved':
        return const Color(0xFF4CAF50);
      case 'rejected':
        return const Color(0xFFF44336);
      default:
        return const Color(0xFF757575);
    }
  }
}
