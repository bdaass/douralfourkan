import 'package:cloud_firestore/cloud_firestore.dart' as firestore;

import 'common_functions.dart';
import 'dashboard_content_service.dart';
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
  final String? teacherPhone;
  final String? supervisorName;
  final String? details;
  final String status;
  final DateTime? requestedAt;

  const DashboardAdminRequest({
    required this.id,
    required this.type,
    required this.branch,
    this.section,
    this.teacherName,
    this.teacherPhone,
    this.supervisorName,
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
      teacherPhone: data['teacherPhone']?.toString(),
      supervisorName: data['supervisorName']?.toString(),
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
      case 'add_teacher':
      case 'add_section_with_teacher':
        return 'إضافة حلقة مع معلم';
      default:
        return type;
    }
  }

  String get statusLabel {
    switch (status) {
      case 'pending_director':
        return 'بانتظار موافقة المدير';
      case 'pending_supervisor':
        return 'بانتظار موافقة المشرف';
      case 'approved':
        return 'تمت الموافقة';
      case 'rejected':
        return 'مرفوض';
      default:
        return status;
    }
  }
}

class DashboardRegistrationService {
  static final _db = firestore.FirebaseFirestore.instance;
  static final Map<String, Stream<List<DashboardRegistration>>>
      _registrationBranchStreams = {};
  static final Map<String, Stream<List<DashboardAdminRequest>>>
      _adminBranchStreams = {};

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
    return _registrations.snapshots().map(
      (snap) {
        final pending = snap.docs
            .map(DashboardRegistration.fromDoc)
            .where((reg) => reg.status == 'pending_admin')
            .toList();
        pending.sort(
          (a, b) => (b.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(a.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
        );
        return pending.take(50).toList();
      },
    );
  }

  static Stream<List<DashboardRegistration>> watchPendingRegistrationsForBranch(
    String branch,
  ) {
    final trimmed = branch.trim();
    return _registrationBranchStreams.putIfAbsent(
      trimmed,
      () => _pendingRegistrationsForBranchStream(trimmed),
    );
  }

  static Stream<List<DashboardRegistration>> _pendingRegistrationsForBranchStream(
    String branch,
  ) {
    return _registrations.snapshots().map((snap) {
      final pending = snap.docs
          .map(DashboardRegistration.fromDoc)
          .where(
            (reg) =>
                reg.status == 'pending_supervisor' &&
                _branchMatches(reg.branch, branch),
          )
          .toList();
      pending.sort(
        (a, b) => (b.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      return pending.take(30).toList();
    });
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

    final error = await StudentRequestService.addStudentDirect(
      branch: reg.branch,
      section: section.trim(),
      name: reg.studentName,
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

  static Future<String?> submitAdminRequest({
    required String type,
    required String branch,
    String? section,
    String? teacherName,
    String? teacherPhone,
    String? supervisorName,
    String? details,
  }) async {
    if (branch.trim().isEmpty) return 'اسم الفرع مطلوب';

    final normalizedType = type == 'add_section' || type == 'add_teacher'
        ? 'add_section_with_teacher'
        : type;

    if (normalizedType == 'add_branch') {
      if (supervisorName == null || supervisorName.trim().isEmpty) {
        return 'اسم مشرف الفرع مطلوب';
      }
    }

    if (normalizedType == 'add_section_with_teacher') {
      if (section == null || section.trim().isEmpty) {
        return 'اسم الحلقة مطلوب';
      }
      if (teacherName == null || teacherName.trim().isEmpty) {
        return 'اسم معلم الحلقة مطلوب';
      }
      if (teacherPhone == null || teacherPhone.trim().isEmpty) {
        return 'رقم هاتف المعلم مطلوب';
      }
    }

    final status =
        normalizedType == 'add_branch' ? 'pending_director' : 'pending_supervisor';

    try {
      await _adminRequests.add({
        'type': normalizedType,
        'branch': branch.trim(),
        if (section != null) 'section': section.trim(),
        if (teacherName != null) 'teacherName': teacherName.trim(),
        if (teacherPhone != null) 'teacherPhone': teacherPhone.trim(),
        if (supervisorName != null) 'supervisorName': supervisorName.trim(),
        if (details != null && details.isNotEmpty) 'details': details.trim(),
        'status': status,
        'requestedAt': firestore.FieldValue.serverTimestamp(),
      });
      return null;
    } on firestore.FirebaseException catch (e) {
      return 'تعذّر إرسال الطلب (${e.code})';
    }
  }

  static bool _branchMatches(String requestBranch, String branch) {
    return requestBranch.trim() == branch.trim();
  }

  static List<DashboardAdminRequest> _sortAdminRequestsByDate(
    List<DashboardAdminRequest> requests,
  ) {
    final sorted = List<DashboardAdminRequest>.from(requests);
    sorted.sort(
      (a, b) => (b.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );
    return sorted;
  }

  static Stream<List<DashboardAdminRequest>> watchPendingDirectorBranchRequests() {
    return _adminRequests.snapshots().map(
      (snap) => _sortAdminRequestsByDate(
        snap.docs
            .map(DashboardAdminRequest.fromDoc)
            .where(
              (request) =>
                  request.status == 'pending_director' &&
                  request.type == 'add_branch',
            )
            .toList(),
      ),
    );
  }

  static Future<String?> directorApproveBranchRequest({
    required DashboardAdminRequest request,
    required String directorName,
  }) async {
    if (request.type != 'add_branch') return 'نوع الطلب غير صالح';
    final branchName = request.branch.trim();
    if (branchName.isEmpty) return 'اسم الفرع مطلوب';
    final supervisorName = request.supervisorName?.trim() ?? '';
    if (supervisorName.isEmpty) return 'اسم مشرف الفرع مطلوب';

    final existing = await _db.collection('brancheslist').get();
    final taken = existing.docs.any(
      (doc) => (doc.data()['name']?.toString() ?? '').trim() == branchName,
    );
    if (taken) return 'هذا الفرع موجود بالفعل';

    final branchDocId = branchName.replaceAll('/', '_').trim();
    final batch = _db.batch();

    batch.set(_db.collection('brancheslist').doc(branchDocId), {
      'name': branchName,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('branches').doc(branchName), {
      'name': branchName,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
    batch.set(
      _db
          .collection('branches')
          .doc(branchName)
          .collection('supervisors')
          .doc(),
      {
        'name': supervisorName,
        'password': supervisorName,
        'createdAt': firestore.FieldValue.serverTimestamp(),
      },
    );
    batch.set(_db.collection('dashboard_branches').doc(branchDocId), {
      'name': branchName,
      'location': 'عكار — لبنان',
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));
    batch.update(_adminRequests.doc(request.id), {
      'status': 'approved',
      'reviewedBy': directorName,
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await DashboardContentService.refreshBranchesInCache();
    return null;
  }

  static Future<void> directorRejectBranchRequest(String id) async {
    await _adminRequests.doc(id).update({
      'status': 'rejected',
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  static Future<String?> supervisorApproveSectionRequest({
    required DashboardAdminRequest request,
    required String supervisorName,
  }) async {
    if (request.type != 'add_section_with_teacher' &&
        request.type != 'add_section' &&
        request.type != 'add_teacher') {
      return 'نوع الطلب غير صالح';
    }

    final branch = request.branch.trim();
    final section = request.section?.trim() ?? '';
    final teacherName = request.teacherName?.trim() ?? '';
    final teacherPhone = request.teacherPhone?.trim() ?? '';
    if (branch.isEmpty || section.isEmpty || teacherName.isEmpty) {
      return 'بيانات الحلقة غير مكتملة';
    }
    if (teacherPhone.isEmpty) {
      return 'رقم هاتف المعلم مطلوب';
    }

    final sectionRef = _db
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section);

    final sectionSnap = await sectionRef.get();
    if (sectionSnap.exists) return 'الحلقة موجودة بالفعل';

    final teacherRef = sectionRef.collection('teachers').doc();
    final batch = _db.batch();
    batch.set(sectionRef, {
      'name': section,
      'teacherName': teacherName,
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
    batch.set(teacherRef, {
      'name': teacherName,
      'password': teacherName,
      'phone': teacherPhone,
      'gender': 'ذكر',
      'createdAt': firestore.FieldValue.serverTimestamp(),
    });
    batch.update(_adminRequests.doc(request.id), {
      'status': 'approved',
      'handledBy': supervisorName,
      'handledAt': firestore.FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return null;
  }

  static Stream<List<DashboardAdminRequest>> watchOpenAdminRequests() {
    return _adminRequests.snapshots().map(
      (snap) => _sortAdminRequestsByDate(
        snap.docs
            .map(DashboardAdminRequest.fromDoc)
            .where(
              (request) =>
                  request.status == 'pending_director' ||
                  request.status == 'pending_supervisor',
            )
            .toList(),
      ),
    );
  }

  static Stream<List<DashboardAdminRequest>> watchAllPendingAdminRequests() {
    return _adminRequests.snapshots().map(
      (snap) => _sortAdminRequestsByDate(
        snap.docs
            .map(DashboardAdminRequest.fromDoc)
            .where((request) => request.status == 'pending_supervisor')
            .toList(),
      ),
    );
  }

  static Stream<List<DashboardAdminRequest>> watchPendingAdminRequestsForBranch(
    String branch,
  ) {
    final trimmed = branch.trim();
    return _adminBranchStreams.putIfAbsent(
      trimmed,
      () => _pendingAdminRequestsForBranchStream(trimmed),
    );
  }

  static Stream<List<DashboardAdminRequest>> _pendingAdminRequestsForBranchStream(
    String branch,
  ) {
    return _adminRequests.snapshots().map(
      (snap) => _sortAdminRequestsByDate(
        snap.docs
            .map(DashboardAdminRequest.fromDoc)
            .where(
              (request) =>
                  request.status == 'pending_supervisor' &&
                  _branchMatches(request.branch, branch),
            )
            .toList(),
      ),
    );
  }

  static Future<void> markAdminRequestHandled(String id) async {
    await _adminRequests.doc(id).update({
      'status': 'acknowledged',
      'handledAt': firestore.FieldValue.serverTimestamp(),
    });
  }

  static Future<String?> processAdminRequest({
    required DashboardAdminRequest request,
    required String supervisorName,
  }) async {
    if (request.type == 'add_section_with_teacher' ||
        request.type == 'add_section' ||
        request.type == 'add_teacher') {
      return supervisorApproveSectionRequest(
        request: request,
        supervisorName: supervisorName,
      );
    }
    if (request.type == 'add_branch') {
      return 'طلب إضافة الفرع يحتاج موافقة المدير';
    }
    await markAdminRequestHandled(request.id);
    return null;
  }
}
