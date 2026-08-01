import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../common_functions.dart';
import '../password_reset_service.dart';
import '../static_classes.dart';
import '../student_request_service.dart';
import '../web.dart';
import 'teacher_add_student.dart';
import 'teacher_edit_student.dart';

class TeacherStudentManagePage extends StatefulWidget {
  final String teacherName;
  final String branch;
  final String section;
  final List<String> studentsNames;
  final List<Student> studentsList;

  const TeacherStudentManagePage({
    super.key,
    required this.teacherName,
    required this.branch,
    required this.section,
    required this.studentsNames,
    required this.studentsList,
  });

  @override
  State<TeacherStudentManagePage> createState() => _TeacherStudentManagePageState();
}

class _TeacherStudentManagePageState extends State<TeacherStudentManagePage> {
  Future<void> _openAddStudent() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => TeacherAddStudentPage(
          teacherName: widget.teacherName,
          branch: widget.branch,
          section: widget.section,
        ),
      ),
    );
    if (added == true && mounted) setState(() {});
  }

  Future<void> _openEditStudent(Student student) async {
    final info = student.studentInfo;
    final edited = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => TeacherEditStudentPage(
          teacherName: widget.teacherName,
          branch: widget.branch,
          section: widget.section,
          studentDocId: info['studentID']?.toString() ?? '',
          studentName: info['studentName']?.toString() ?? '',
          phone: info['studentPhone']?.toString() ?? '',
          birthday: info['birthday']?.toString() ?? '',
          gender: info['studentGender']?.toString() ?? 'ذكر',
        ),
      ),
    );
    if (edited == true && mounted) setState(() {});
  }

  Student? _findStudent(String name) {
    for (final student in widget.studentsList) {
      if (student.studentInfo['studentName'] == name) {
        return student;
      }
    }
    return null;
  }

  Future<void> _initStudentPassword(Student student) async {
    final info = student.studentInfo;
    final studentName = info['studentName']?.toString().trim() ?? '';
    if (studentName.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تهيئة كلمة المرور'),
        content: Text(
          'هل تريد تهيئة كلمة مرور الطالب "$studentName" لتكون نفس اسم المستخدم؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تهيئة'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت لتهيئة كلمة المرور');
      return;
    }

    final error = await PasswordResetService.resetStudentPasswordToUsername(
      branch: widget.branch,
      section: widget.section,
      studentName: studentName,
      studentDocId: info['studentID']?.toString(),
    );

    if (error != null) {
      showToast(error);
      return;
    }

    showToast('تمت تهيئة كلمة مرور الطالب إلى اسمه');
  }

  Future<void> _requestRemove(String studentName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('طلب حذف طالب'),
        content: Text(
          'هل تريد إرسال طلب حذف الطالب "$studentName" إلى مشرف الفرع للموافقة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إرسال الطلب'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت لإرسال الطلب');
      return;
    }

    String? studentDocId;
    for (final student in widget.studentsList) {
      if (student.studentInfo['studentName'] == studentName) {
        studentDocId = student.studentInfo['studentID']?.toString();
        break;
      }
    }

    final error = await StudentRequestService.submitRemoveRequest(
      branch: widget.branch,
      section: widget.section,
      teacherName: widget.teacherName,
      studentName: studentName,
      studentDocId: studentDocId,
    );

    if (error != null) {
      showToast(error);
      return;
    }

    showToast('تم إرسال طلب الحذف إلى المشرف للموافقة');
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      body: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة الطلاب'),
          backgroundColor: const Color(0xFF009688),
          foregroundColor: Colors.white,
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openAddStudent,
          backgroundColor: const Color(0xFF009688),
          icon: const Icon(Icons.person_add, color: Colors.white),
          label: const Text('إضافة طالب', style: TextStyle(color: Colors.white)),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2F1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'الفرع: ${widget.branch}  |  الحلقة: ${widget.section}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  const Text(
                    'طلاب الحلقة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 8),
                  if (widget.studentsNames.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'لا يوجد طلاب في هذه الحلقة',
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ...widget.studentsNames.map((name) {
                      final student = _findStudent(name);
                      return Card(
                        child: ListTile(
                          title: Text(name, textAlign: TextAlign.right),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.lock_reset, color: Color(0xFF00796B)),
                                tooltip: 'تهيئة كلمة المرور',
                                onPressed: student == null
                                    ? null
                                    : () => _initStudentPassword(student),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, color: Color(0xFF2196F3)),
                                tooltip: 'طلب تعديل',
                                onPressed: student == null
                                    ? null
                                    : () => _openEditStudent(student),
                              ),
                              IconButton(
                                icon: const Icon(Icons.person_remove, color: Colors.red),
                                tooltip: 'طلب حذف',
                                onPressed: () => _requestRemove(name),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  const Text(
                    'طلباتي الأخيرة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: StudentRequestService.watchTeacherRequests(
                      branch: widget.branch,
                      teacherName: widget.teacherName,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final requests = snapshot.data ?? [];
                      if (requests.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'لا توجد طلبات سابقة',
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      return Column(
                        children: requests.map(_buildRequestTile).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestTile(Map<String, dynamic> request) {
    final status = request['status']?.toString() ?? 'pending';
    final type = request['requestType']?.toString() ?? '';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          '${StudentRequestService.requestTypeLabel(type)}: ${request['studentName']}',
          textAlign: TextAlign.right,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          StudentRequestService.statusLabel(status),
          textAlign: TextAlign.right,
          style: TextStyle(color: StudentRequestService.statusColor(status)),
        ),
        leading: Icon(
          StudentRequestService.requestTypeIcon(type),
          color: StudentRequestService.statusColor(status),
        ),
      ),
    );
  }
}
