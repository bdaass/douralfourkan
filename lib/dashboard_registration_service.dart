import 'package:cloud_firestore/cloud_firestore.dart' as firestore;

import 'student_request_service.dart';

class DashboardRegistration {
  final String id;
  final String branch;
  final String section;
  final String studentName;
  final String phone;
  final String birthday;
  final String gender;
  final String status;
  final DateTime? requestedAt;

  const DashboardRegistration({
    required this.id,
    required this.branch,
    required this.section,
    required this.studentName,
    required this.phone,
    required this.birthday,
    required this.gender,
    required this.status,
    this.requestedAt,
  });

  factory DashboardRegistration.fromDoc(
    firestore.DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final ts = data['requestedAt'];
    return DashboardRegistration(
      id: doc.id,
      branch: data['branch']?.toString() ?? '',
      section: data['section']?.toString() ?? '',
      studentName: data['studentName']?.toString() ?? '',
      phone: data['phone']?.toString() ?? '',
      birthday: data['birthday']?.toString() ?? '',
      gender: data['gender']?.toString() ?? '',
      status: data['status']?.toString() ?? 'pending_admin',
      requestedAt: ts is firestore.Timestamp ? ts.toDate() : null,
    );
  }
}

class DashboardAdminRequest {
  final String id;
  final String type;
  final String branch;
  final String? section;
  final String? teacherName;
  final String? details;
  final String status;
  final DateTime? requestedAt;

  const DashboardAdminRequest({
    required this.id,
    required this.type,
    required this.branch,
    this.section,
    this.teacherName,
    this.details,
    required this.status,
    this.requestedAt,
  });

  factory DashboardAdminRequest.fromDoc(
    firestore.DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final ts = data['requestedAt'];
    return DashboardAdminRequest(
      id: doc.id,
      type: data['type']?.toString() ?? '',
      branch: data['branch']?.toString() ?? '',
      section: data['section']?.toString(),
      teacherName: data['teacherName']?.toString(),
      details: data['details']?.toString(),
      status: data['status']?.toString() ?? 'pending_supervisor',
      requestedAt: ts is firestore.Timestamp ? ts.toDate() : null,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'add_branch':
        return 'إضافة فرع';
      case 'add_section':
        return 'إضافة حلقة';
      case 'add_teacher':
        return 'إضافة معلم';
      default:
        return type;
    }
  }
}

class DashboardRegistrationService {
  static final _db = firestore.FirebaseFirestore.instance;

  static firestore.CollectionReference<Map<String, dynamic>> get _registrations =>
      _db.collection('dashboard_registrations');

  static firestore.CollectionReference<Map<String, dynamic>> get _adminRequests =>
      _db.collection('dashboard_admin_requests');

  static Future<String?> submitPublicRegistration({
    required String branch,
    required String studentName,
    required String phone,
    required String birthday,
    required String gender,
  }) async {
    if (studentName.trim().isEmpty) return 'الاسم مطلوب';
    if (phone.trim().isEmpty) return 'رقم الهاتف مطلوب';
    if (birthday.trim().isEmpty) return 'تاريخ الميلاد مطلوب';

    final duplicate = await _registrations
        .where('branch', isEqualTo: branch)
        .where('status', whereIn: ['pending_admin', 'pending_supervisor'])
        .get();
    final nameTaken = duplicate.docs.any(
      (doc) =>
          (doc.data()['studentName']?.toString() ?? '').trim() ==
          studentName.trim(),
    );
    if (nameTaken) {
      return 'يوجد طلب تسجيل معلّق بهذا الاسم';
    }

    await _registrations.add({
      'branch': branch,
      'section': '',
      'studentName': studentName.trim(),
      'phone': phone.trim(),
      'birthday': birthday.trim(),
      'gender': gender,
      'status': 'pending_admin',
      'requestedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Stream<List<DashboardRegistration>> watchPendingRegistrations() {
    return _registrations
        .where('status', isEqualTo: 'pending_admin')
        .orderBy('requestedAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snap) => snap.docs.map(DashboardRegistration.fromDoc).toList(),
        );
  }

  static Stream<List<DashboardRegistration>> watchPendingRegistrationsForBranch(
    String branch,
  ) {
    return _registrations
        .where('status', isEqualTo: 'pending_supervisor')
        .where('branch', isEqualTo: branch)
        .orderBy('requestedAt', descending: true)
        .limit(30)
        .snapshots()
        .map((snap) => snap.docs.map(DashboardRegistration.fromDoc).toList());
  }

  static Future<String?> approveRegistration(DashboardRegistration reg) async {
    await _registrations.doc(reg.id).update({
      'status': 'pending_supervisor',
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Future<String?> supervisorApproveRegistration({
    required DashboardRegistration reg,
    required String section,
    required String supervisorName,
  }) async {
    if (section.trim().isEmpty) return 'اختر الحلقة';

    final exists = await StudentRequestService.studentExistsInSection(
      branch: reg.branch,
      section: section,
      studentName: reg.studentName,
    );
    if (exists) return 'يوجد طالب بهذا الاسم في الحلقة';

    final teacherName =
        await _defaultTeacherForSection(reg.branch, section.trim());
    final error = await StudentRequestService.submitAddRequest(
      branch: reg.branch,
      section: section.trim(),
      teacherName: teacherName,
      studentName: reg.studentName,
      phone: reg.phone,
      birthday: reg.birthday,
      gender: reg.gender,
    );
    if (error != null) return error;

    await _registrations.doc(reg.id).update({
      'status': 'approved',
      'section': section.trim(),
      'supervisorName': supervisorName,
      'supervisorApprovedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Future<void> rejectRegistration(String id) async {
    await _registrations.doc(id).update({
      'status': 'rejected',
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  static Future<String> _defaultTeacherForSection(
    String branch,
    String section,
  ) async {
    final snap = await _db
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('teachers')
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return 'الإدارة';
    return snap.docs.first.data()['name']?.toString() ?? 'الإدارة';
  }

  static Future<String?> submitAdminRequest({
    required String type,
    required String branch,
    String? section,
    String? teacherName,
    String? details,
  }) async {
    if (branch.trim().isEmpty) return 'اسم الفرع مطلوب';
    if (type == 'add_section' && (section == null || section.trim().isEmpty)) {
      return 'اسم الحلقة مطلوب';
    }
    if (type == 'add_teacher' &&
        (teacherName == null || teacherName.trim().isEmpty)) {
      return 'اسم المعلم مطلوب';
    }

    await _adminRequests.add({
      'type': type,
      'branch': branch.trim(),
      if (section != null) 'section': section.trim(),
      if (teacherName != null) 'teacherName': teacherName.trim(),
      if (details != null && details.isNotEmpty) 'details': details.trim(),
      'status': 'pending_supervisor',
      'requestedAt': firestore.FieldValue.serverTimestamp(),
    });
    return null;
  }

  static Stream<List<DashboardAdminRequest>> watchAllPendingAdminRequests() {
    return _adminRequests
        .where('status', isEqualTo: 'pending_supervisor')
        .orderBy('requestedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(DashboardAdminRequest.fromDoc).toList());
  }

  static Stream<List<DashboardAdminRequest>> watchPendingAdminRequestsForBranch(
    String branch,
  ) {
    return _adminRequests
        .where('status', isEqualTo: 'pending_supervisor')
        .where('branch', isEqualTo: branch)
        .orderBy('requestedAt', descending: true)
        .limit(30)
        .snapshots()
        .map((snap) => snap.docs.map(DashboardAdminRequest.fromDoc).toList());
  }

  static Future<void> markAdminRequestHandled(String id) async {
    await _adminRequests.doc(id).update({
      'status': 'acknowledged',
      'handledAt': firestore.FieldValue.serverTimestamp(),
    });
  }
}
