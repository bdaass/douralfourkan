import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import 'package:flutter/material.dart' show Color;

class StudentRequestService {
  static DateTime? _requestDate(dynamic value) {
    if (value is firestore.Timestamp) return value.toDate();
    return null;
  }

  static firestore.CollectionReference _requestsRef(String branch) {
    return firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('student_requests');
  }

  static Future<bool> _hasDuplicatePending({
    required String branch,
    required String requestType,
    required String studentName,
    required String section,
  }) async {
    final snapshot = await _requestsRef(branch)
        .where('status', isEqualTo: 'pending')
        .get();

    return snapshot.docs.any((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['requestType'] == requestType &&
          data['studentName'] == studentName &&
          data['section'] == section;
    });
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

  static Stream<List<Map<String, dynamic>>> watchPendingRequests(String branch) {
    return _requestsRef(branch)
        .where('status', isEqualTo: 'pending')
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
          return requests;
        });
  }

  static Stream<List<Map<String, dynamic>>> watchTeacherRequests({
    required String branch,
    required String teacherName,
  }) {
    return _requestsRef(branch)
        .where('teacherName', isEqualTo: teacherName)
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
    final snapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('students')
        .where('name', isEqualTo: studentName)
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
    final exists = await studentExistsInSection(
      branch: branch,
      section: section,
      studentName: name,
    );
    if (exists) return 'الطالب باسم $name موجود بالفعل.';

    await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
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
  }) async {
    final dbRef = realtimedatabase.FirebaseDatabase.instance.ref();

    if (studentDocId != null && studentDocId.isNotEmpty) {
      final doc = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .doc(section)
          .collection('students')
          .doc(studentDocId)
          .get();
      if (!doc.exists) return 'لم يتم العثور على الطالب "$studentName".';
      final studentData = doc.data() as Map<String, dynamic>;
      await dbRef
          .child('branches')
          .child(branch)
          .child('sections')
          .child(section)
          .child('students')
          .child(doc.id)
          .set({
        'name': studentData['name'],
        'phone': studentData['phone'],
        'gender': studentData['gender'],
        'password': studentData['password'],
        'birthday': studentData['birthday'],
      });
      await doc.reference.delete();
      return null;
    }

    final snapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(branch)
        .collection('sections')
        .doc(section)
        .collection('students')
        .where('name', isEqualTo: studentName)
        .get();

    if (snapshot.docs.isEmpty) {
      return 'لم يتم العثور على الطالب "$studentName".';
    }

    for (final studentDoc in snapshot.docs) {
      final studentData = studentDoc.data();
      await dbRef
          .child('branches')
          .child(branch)
          .child('sections')
          .child(section)
          .child('students')
          .child(studentDoc.id)
          .set({
        'name': studentData['name'],
        'phone': studentData['phone'],
        'gender': studentData['gender'],
        'password': studentData['password'],
        'birthday': studentData['birthday'],
      });
      await studentDoc.reference.delete();
    }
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

    final requestType = data['requestType'] as String;
    final section = data['section'] as String;
    final studentName = data['studentName'] as String;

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
      );
      if (error != null) throw Exception(error);
    } else {
      throw Exception('نوع الطلب غير معروف');
    }

    await docRef.update({
      'status': 'approved',
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
      'reviewedBy': supervisorName,
    });
  }

  static Future<void> rejectRequest({
    required String branch,
    required String requestId,
    required String supervisorName,
    String? reason,
  }) async {
    await _requestsRef(branch).doc(requestId).update({
      'status': 'rejected',
      'reviewedAt': firestore.FieldValue.serverTimestamp(),
      'reviewedBy': supervisorName,
      'rejectionReason': reason ?? '',
    });
  }

  static String requestTypeLabel(String type) {
    return type == 'add' ? 'إضافة طالب' : 'حذف طالب';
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
