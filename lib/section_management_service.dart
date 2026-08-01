import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import 'package:flutter/foundation.dart';

import 'SQLITE.dart';
import 'student_archive_service.dart';

class SectionCreateResult {
  final String? error;
  final String? sectionName;
  final String? teacherId;
  final String? teacherName;
  final String? teacherGender;

  const SectionCreateResult._({
    this.error,
    this.sectionName,
    this.teacherId,
    this.teacherName,
    this.teacherGender,
  });

  factory SectionCreateResult.failure(String error) =>
      SectionCreateResult._(error: error);

  factory SectionCreateResult.success({
    required String sectionName,
    required String teacherId,
    required String teacherName,
    required String teacherGender,
  }) =>
      SectionCreateResult._(
        sectionName: sectionName,
        teacherId: teacherId,
        teacherName: teacherName,
        teacherGender: teacherGender,
      );

  bool get ok => error == null;
}

/// Creates and deletes branch sections (with required teacher) for supervisors.
class SectionManagementService {
  static firestore.FirebaseFirestore get _db => firestore.FirebaseFirestore.instance;

  static bool _isValidName(String value) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty && !trimmed.contains('/');
  }

  /// Creates a section document and its teacher.
  static Future<SectionCreateResult> createSectionWithTeacher({
    required String branch,
    required String sectionName,
    required String teacherName,
    required String teacherPhone,
    String teacherGender = 'ذكر',
    String? supervisorId,
  }) async {
    final normalizedBranch = branch.trim();
    final section = sectionName.trim();
    final teacher = teacherName.trim();
    final phone = teacherPhone.trim();
    final gender = teacherGender.trim().isEmpty ? 'ذكر' : teacherGender.trim();

    if (!_isValidName(normalizedBranch)) {
      return SectionCreateResult.failure('اسم الفرع مطلوب');
    }
    if (!_isValidName(section)) {
      return SectionCreateResult.failure('اسم الحلقة مطلوب');
    }
    if (!_isValidName(teacher)) {
      return SectionCreateResult.failure('اسم المعلم مطلوب');
    }
    if (phone.isEmpty) {
      return SectionCreateResult.failure('رقم هاتف المعلم مطلوب');
    }

    final sectionRef = _db
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(section);

    final existing = await sectionRef.get();
    if (existing.exists) {
      return SectionCreateResult.failure('الحلقة موجودة بالفعل');
    }

    final teacherRef = sectionRef.collection('teachers').doc();
    final batch = _db.batch();
    batch.set(sectionRef, {
      'name': section,
      'teacherName': teacher,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
    batch.set(teacherRef, {
      'name': teacher,
      'password': teacher,
      'phone': phone,
      'gender': gender,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
    await batch.commit();

    if (!kIsWeb) {
      try {
        await sqlDatabaseHelper.insertSection({
          'sectionName': section,
          'teacherName': teacher,
          'teacherGender': gender,
          'supervisorID':
              (supervisorId?.trim().isNotEmpty == true) ? supervisorId!.trim() : 'sup',
        });
      } catch (_) {}
    }

    return SectionCreateResult.success(
      sectionName: section,
      teacherId: teacherRef.id,
      teacherName: teacher,
      teacherGender: gender,
    );
  }

  /// Deletes a section after archiving all of its students (memorization history
  /// kept under `branches/{branch}/archived_students`).
  static Future<String?> deleteSection({
    required String branch,
    required String sectionName,
    String? teacherName,
    String? removedByName,
  }) async {
    final normalizedBranch = branch.trim();
    final section = sectionName.trim();

    if (!_isValidName(normalizedBranch)) return 'اسم الفرع مطلوب';
    if (!_isValidName(section)) return 'اسم الحلقة مطلوب';

    final sectionRef = _db
        .collection('branches')
        .doc(normalizedBranch)
        .collection('sections')
        .doc(section);

    final sectionSnap = await sectionRef.get();
    if (!sectionSnap.exists) return 'الحلقة غير موجودة';

    final resolvedTeacher = teacherName?.trim().isNotEmpty == true
        ? teacherName!.trim()
        : sectionSnap.data()?['teacherName']?.toString().trim() ?? '';

    try {
      await StudentArchiveService.archiveAllStudentsInSection(
        branch: normalizedBranch,
        section: section,
        teacherName: resolvedTeacher,
        removedByRole: 'supervisor',
        removedByName: removedByName,
        reason: 'section_delete',
      );
    } catch (e) {
      return 'تعذّر أرشفة طلاب الحلقة: $e';
    }

    final teachersSnap = await sectionRef.collection('teachers').get();
    var batch = _db.batch();
    var ops = 0;

    Future<void> commitIfNeeded({bool force = false}) async {
      if (ops == 0) return;
      if (!force && ops < 400) return;
      await batch.commit();
      batch = _db.batch();
      ops = 0;
    }

    for (final teacherDoc in teachersSnap.docs) {
      batch.delete(teacherDoc.reference);
      ops++;
      await commitIfNeeded();
    }

    batch.delete(sectionRef);
    ops++;
    await commitIfNeeded(force: true);

    try {
      await realtimedatabase.FirebaseDatabase.instance
          .ref()
          .child('branches')
          .child(normalizedBranch)
          .child('sections')
          .child(section)
          .remove();
    } catch (_) {}

    try {
      await realtimedatabase.FirebaseDatabase.instance
          .ref()
          .child('homeworks')
          .child('branches')
          .child(normalizedBranch)
          .child('sections')
          .child(section)
          .remove();
    } catch (_) {}

    if (!kIsWeb) {
      try {
        await sqlDatabaseHelper.deleteSection(section);
      } catch (_) {}
    }

    return null;
  }
}
