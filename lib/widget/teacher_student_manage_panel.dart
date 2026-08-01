import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../password_reset_service.dart';
import '../static_classes.dart';
import '../student_request_service.dart';
import '../pages/teacher_add_student.dart';
import '../pages/teacher_edit_student.dart';

class TeacherStudentManagePanel extends StatefulWidget {
  final String teacherName;
  final String branch;
  final String section;
  final List<String> studentsNames;
  final List<Student> studentsList;
  final int requestsRefreshToken;

  const TeacherStudentManagePanel({
    super.key,
    required this.teacherName,
    required this.branch,
    required this.section,
    required this.studentsNames,
    required this.studentsList,
    this.requestsRefreshToken = 0,
  });

  @override
  State<TeacherStudentManagePanel> createState() =>
      _TeacherStudentManagePanelState();
}

class _TeacherStudentManagePanelState extends State<TeacherStudentManagePanel> {
  List<Map<String, dynamic>> _requests = [];
  bool _loadingRequests = false;
  bool _requestsExpanded = false;
  int _loadedRefreshToken = -1;
  String? _processingRequestId;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  @override
  void didUpdateWidget(covariant TeacherStudentManagePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.requestsRefreshToken != widget.requestsRefreshToken) {
      _loadRequests();
    }
  }

  Future<void> _loadRequests() async {
    if (_loadingRequests) return;
    setState(() => _loadingRequests = true);
    try {
      final requests = await StudentRequestService.fetchTeacherRequests(
        branch: widget.branch,
        teacherName: widget.teacherName,
      );
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _loadedRefreshToken = widget.requestsRefreshToken;
        _loadingRequests = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingRequests = false);
    }
  }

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
    if (added == true && mounted) _loadRequests();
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
    if (edited == true && mounted) _loadRequests();
  }

  Student? _findStudent(String name) {
    for (final student in widget.studentsList) {
      if (student.studentInfo['studentName'] == name) return student;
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
    if (mounted) _loadRequests();
  }

  Future<bool> _ensureOnline() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت');
      return false;
    }
    return true;
  }

  Future<void> _cancelRequest(Map<String, dynamic> request) async {
    final studentName = request['studentName']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: Text('هل تريد إلغاء طلب "$studentName"؟ لن يراه المشرف بعد الإلغاء.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إلغاء الطلب'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!await _ensureOnline()) return;

    final requestId = request['id']?.toString() ?? '';
    setState(() => _processingRequestId = requestId);
    try {
      final error = await StudentRequestService.cancelRequest(
        branch: widget.branch,
        requestId: requestId,
        teacherName: widget.teacherName,
      );
      if (error != null) {
        showToast(error);
        return;
      }
      showToast('تم إلغاء الطلب');
      if (mounted) await _loadRequests();
    } finally {
      if (mounted) setState(() => _processingRequestId = null);
    }
  }

  Future<void> _deleteRequest(Map<String, dynamic> request) async {
    final studentName = request['studentName']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الطلب'),
        content: Text('حذف طلب "$studentName" من القائمة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!await _ensureOnline()) return;

    final requestId = request['id']?.toString() ?? '';
    setState(() => _processingRequestId = requestId);
    try {
      final error = await StudentRequestService.deleteRequest(
        branch: widget.branch,
        requestId: requestId,
        teacherName: widget.teacherName,
      );
      if (error != null) {
        showToast(error);
        return;
      }
      if (mounted) await _loadRequests();
    } finally {
      if (mounted) setState(() => _processingRequestId = null);
    }
  }

  Future<void> _clearCompletedRequests() async {
    final completed = StudentRequestService.completedCount(_requests);
    if (completed == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('مسح الطلبات المنتهية'),
        content: Text('حذف $completed طلباً منتهياً (موافق عليها أو مرفوضة)؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('مسح الكل'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!await _ensureOnline()) return;

    setState(() => _processingRequestId = 'bulk');
    try {
      final deleted = await StudentRequestService.clearCompletedRequests(
        branch: widget.branch,
        teacherName: widget.teacherName,
      );
      showToast(deleted > 0 ? 'تم مسح $deleted طلباً' : 'لا توجد طلبات منتهية');
      if (mounted) await _loadRequests();
    } finally {
      if (mounted) setState(() => _processingRequestId = null);
    }
  }

  Widget _buildRequestsSection() {
    final pendingCount = StudentRequestService.pendingCount(_requests);
    final completedCount = StudentRequestService.completedCount(_requests);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const SizedBox(height: 8),
        InkWell(
          onTap: () {
            setState(() => _requestsExpanded = !_requestsExpanded);
            if (_requestsExpanded &&
                _loadedRefreshToken != widget.requestsRefreshToken) {
              _loadRequests();
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'طلباتي الأخيرة',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDarker,
                    ),
                  ),
                ),
                if (pendingCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF9800).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$pendingCount معلّق',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  _requestsExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ),
        if (_requestsExpanded) ...[
          const SizedBox(height: 8),
          if (completedCount > 0 && !_loadingRequests)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed:
                    _processingRequestId != null ? null : _clearCompletedRequests,
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: Text('مسح المنتهية ($completedCount)'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.black54,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ),
          if (_loadingRequests)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_requests.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'لا توجد طلبات سابقة',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
            )
          else
            ..._requests.map(_buildRequestTile),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${widget.studentsNames.length} طالب في الحلقة',
                style: const TextStyle(color: Colors.black54),
              ),
            ),
            FilledButton.icon(
              onPressed: _openAddStudent,
              icon: const Icon(Icons.person_add_rounded, size: 20),
              label: const Text('إضافة طالب'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (widget.studentsNames.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'لا يوجد طلاب في هذه الحلقة',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          )
        else
          ...widget.studentsNames.map((name) {
            final student = _findStudent(name);
            final gender = student?.studentInfo['studentGender']?.toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.infoBanner,
                  backgroundImage: gender != null
                      ? AssetImage(AppAssets.genderIcon(gender))
                      : null,
                  child: gender == null
                      ? const Icon(Icons.person, color: AppColors.primaryDark, size: 20)
                      : null,
                ),
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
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
                      icon: const Icon(Icons.edit_outlined, color: Color(0xFF1976D2)),
                      tooltip: 'طلب تعديل',
                      onPressed:
                          student == null ? null : () => _openEditStudent(student),
                    ),
                    IconButton(
                      icon: const Icon(Icons.person_remove_outlined, color: Color(0xFFD32F2F)),
                      tooltip: 'طلب حذف',
                      onPressed: () => _requestRemove(name),
                    ),
                  ],
                ),
              ),
            );
          }),
        _buildRequestsSection(),
      ],
    );
  }

  Widget _buildRequestTile(Map<String, dynamic> request) {
    final status = request['status']?.toString() ?? 'pending';
    final type = request['requestType']?.toString() ?? '';
    final statusColor = StudentRequestService.statusColor(status);
    final requestId = request['id']?.toString() ?? '';
    final isProcessing = _processingRequestId == requestId;
    final isPending = status == 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: statusColor.withValues(alpha: 0.15),
          child: Icon(
            StudentRequestService.requestTypeIcon(type),
            color: statusColor,
            size: 18,
          ),
        ),
        title: Text(
          '${StudentRequestService.requestTypeLabel(type)}: ${request['studentName']}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          StudentRequestService.statusLabel(status),
          style: TextStyle(color: statusColor, fontSize: 13),
        ),
        trailing: isProcessing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : IconButton(
                icon: Icon(
                  isPending ? Icons.close_rounded : Icons.delete_outline_rounded,
                  color: isPending ? const Color(0xFFE65100) : Colors.black45,
                  size: 22,
                ),
                tooltip: isPending ? 'إلغاء الطلب' : 'حذف من القائمة',
                onPressed: _processingRequestId != null
                    ? null
                    : () => isPending
                        ? _cancelRequest(request)
                        : _deleteRequest(request),
              ),
      ),
    );
  }
}
