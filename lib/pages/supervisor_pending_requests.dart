import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../common_functions.dart';
import '../dashboard_content_service.dart';
import '../dashboard_registration_service.dart';
import '../static_classes.dart';
import '../student_request_service.dart';
import '../web.dart';

class SupervisorPendingRequestsPage extends StatefulWidget {
  final String supervisorName;
  final String branch;

  const SupervisorPendingRequestsPage({
    super.key,
    required this.supervisorName,
    required this.branch,
  });

  @override
  State<SupervisorPendingRequestsPage> createState() =>
      _SupervisorPendingRequestsPageState();
}

class _SupervisorPendingRequestsPageState
    extends State<SupervisorPendingRequestsPage> {
  String? _processingId;
  late final Stream<List<Map<String, dynamic>>> _studentRequestsStream;
  late final Stream<List<DashboardRegistration>> _registrationRequestsStream;
  late final Stream<List<DashboardAdminRequest>> _adminRequestsStream;

  @override
  void initState() {
    super.initState();
    final branch = widget.branch.trim();
    globalcurrentuserbranch = branch;
    globalcurrentusername = widget.supervisorName;
    _studentRequestsStream =
        StudentRequestService.watchPendingRequests(branch);
    _registrationRequestsStream =
        DashboardRegistrationService.watchPendingRegistrationsForBranch(
      branch,
    );
    _adminRequestsStream =
        DashboardRegistrationService.watchPendingAdminRequestsForBranch(
      branch,
    );
  }

  Future<void> _approve(String requestId) async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت');
      return;
    }

    setState(() => _processingId = requestId);
    try {
      await StudentRequestService.approveRequest(
        branch: widget.branch,
        requestId: requestId,
        supervisorName: widget.supervisorName,
      );
      showToast('تمت الموافقة على الطلب');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Future<void> _reject(String requestId, String studentName) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رفض الطلب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('رفض طلب "$studentName"؟'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                labelText: 'سبب الرفض (اختياري)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('رفض'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      reasonController.dispose();
      return;
    }

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      showToast('يتطلب الاتصال بالإنترنت');
      reasonController.dispose();
      return;
    }

    setState(() => _processingId = requestId);
    try {
      await StudentRequestService.rejectRequest(
        branch: widget.branch,
        requestId: requestId,
        supervisorName: widget.supervisorName,
        reason: reasonController.text.trim(),
      );
      showToast('تم رفض الطلب');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      reasonController.dispose();
      if (mounted) setState(() => _processingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      body: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('اعتماد الطلبات'),
            backgroundColor: const Color(0xFF00796B),
            foregroundColor: Colors.white,
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              isScrollable: true,
              tabs: [
                Tab(text: 'طلبات المعلمين'),
                Tab(text: 'تسجيل من الموقع'),
                Tab(text: 'طلبات الحلقات'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _buildStudentRequestsTab(),
              _buildRegistrationRequestsTab(),
              _buildAdminRequestsTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStudentRequestsTab() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _studentRequestsStream,
      initialData: const [],
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذر تحميل طلبات المعلمين.\nقد تحتاج إلى إنشاء فهرس Firestore لهذا الاستعلام.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'لا توجد طلبات من المعلمين',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final requests = snapshot.data!;
        if (requests.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'لا توجد طلبات من المعلمين',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            return _buildRequestCard(request);
          },
        );
      },
    );
  }

  Widget _buildRegistrationRequestsTab() {
    return StreamBuilder<List<DashboardRegistration>>(
      stream: _registrationRequestsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'تعذر تحميل طلبات التسجيل من الموقع',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'لا توجد طلبات تسجيل من الموقع',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final requests = snapshot.data!;
        if (requests.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'لا توجد طلبات تسجيل من الموقع',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: requests.length,
          itemBuilder: (context, index) =>
              _RegistrationApprovalCard(
            registration: requests[index],
            branch: widget.branch,
            supervisorName: widget.supervisorName,
            processingId: _processingId,
            onProcessing: (id) => setState(() => _processingId = id),
            onDone: () => setState(() => _processingId = null),
          ),
        );
      },
    );
  }

  Widget _buildAdminRequestsTab() {
    return StreamBuilder<List<DashboardAdminRequest>>(
      stream: _adminRequestsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'تعذر تحميل طلبات الحلقات',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'لا توجد طلبات حلقات بانتظار الاعتماد',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final requests = snapshot.data!;
        if (requests.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'لا توجد طلبات حلقات بانتظار الاعتماد',
                style: TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: requests.length,
          itemBuilder: (context, index) =>
              _buildAdminRequestCard(requests[index]),
        );
      },
    );
  }

  Future<void> _acknowledgeAdminRequest(DashboardAdminRequest request) async {
    setState(() => _processingId = request.id);
    try {
      final error = await DashboardRegistrationService.processAdminRequest(
        request: request,
        supervisorName: widget.supervisorName,
      );
      if (error != null) {
        showToast(error);
        return;
      }
      showToast('تمت معالجة الطلب بنجاح');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Widget _buildAdminRequestCard(DashboardAdminRequest request) {
    final isProcessing = _processingId == request.id;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              request.typeLabel,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),
            _detailRow('الفرع', request.branch),
            if (request.section != null)
              _detailRow('الحلقة', request.section!),
            if (request.teacherName != null)
              _detailRow('معلم الحلقة', request.teacherName!),
            if (request.teacherPhone != null &&
                request.teacherPhone!.trim().isNotEmpty)
              _detailRow('هاتف المعلم', request.teacherPhone!),
            if (request.details != null && request.details!.isNotEmpty)
              _detailRow('ملاحظات', request.details!),
            const SizedBox(height: 16),
            if (isProcessing)
              const Center(child: CircularProgressIndicator())
            else
              ElevatedButton(
                onPressed: () => _acknowledgeAdminRequest(request),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00796B),
                  foregroundColor: Colors.white,
                ),
                child: const Text('اعتماد وإنشاء الحلقة'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request) {
    final requestId = request['id'] as String;
    final isProcessing = _processingId == requestId;
    final type = request['requestType']?.toString() ?? '';
    final studentName = request['studentName']?.toString() ?? '';
    final teacherName = request['teacherName']?.toString() ?? '';
    final section = request['section']?.toString() ?? '';
    final isAdd = type == 'add';
    final isEdit = type == 'edit';

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  StudentRequestService.requestTypeIcon(type),
                  color: StudentRequestService.requestTypeColor(type),
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    StudentRequestService.requestTypeLabel(type),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(),
            _detailRow('الطالب', studentName),
            _detailRow('الحلقة', section),
            _detailRow('الأستاذ', teacherName),
            if (isAdd) ...[
              _detailRow('الهاتف', request['phone']?.toString() ?? ''),
              _detailRow('تاريخ الميلاد', request['birthday']?.toString() ?? ''),
              _detailRow('الجنس', request['gender']?.toString() ?? ''),
            ],
            if (isEdit) ...[
              const SizedBox(height: 8),
              const Text(
                'التغييرات المطلوبة:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              if ((request['oldName']?.toString() ?? '') !=
                  (request['newName']?.toString() ?? ''))
                _changeRow('الاسم', request['oldName']?.toString() ?? '',
                    request['newName']?.toString() ?? ''),
              if ((request['oldPhone']?.toString() ?? '') !=
                  (request['newPhone']?.toString() ?? ''))
                _changeRow('الهاتف', request['oldPhone']?.toString() ?? '',
                    request['newPhone']?.toString() ?? ''),
              if ((request['oldBirthday']?.toString() ?? '') !=
                  (request['newBirthday']?.toString() ?? ''))
                _changeRow('تاريخ الميلاد', request['oldBirthday']?.toString() ?? '',
                    request['newBirthday']?.toString() ?? ''),
              if ((request['oldGender']?.toString() ?? '') !=
                  (request['newGender']?.toString() ?? ''))
                _changeRow('الجنس', request['oldGender']?.toString() ?? '',
                    request['newGender']?.toString() ?? ''),
            ],
            const SizedBox(height: 16),
            if (isProcessing)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _reject(requestId, studentName),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      child: const Text('رفض'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _approve(requestId),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00796B),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('موافقة'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _changeRow(String label, String oldValue, String newValue) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  oldValue,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.arrow_back, size: 16, color: Colors.grey),
              ),
              Expanded(
                child: Text(
                  newValue,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFF00796B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RegistrationApprovalCard extends StatefulWidget {
  final DashboardRegistration registration;
  final String branch;
  final String supervisorName;
  final String? processingId;
  final ValueChanged<String> onProcessing;
  final VoidCallback onDone;

  const _RegistrationApprovalCard({
    required this.registration,
    required this.branch,
    required this.supervisorName,
    required this.processingId,
    required this.onProcessing,
    required this.onDone,
  });

  @override
  State<_RegistrationApprovalCard> createState() =>
      _RegistrationApprovalCardState();
}

class _RegistrationApprovalCardState extends State<_RegistrationApprovalCard> {
  List<String> _sections = [];
  String? _selectedSection;
  bool _loadingSections = true;

  @override
  void initState() {
    super.initState();
    _loadSections();
  }

  Future<void> _loadSections() async {
    final sections =
        await DashboardContentService.fetchSectionsForBranch(widget.branch);
    if (!mounted) return;
    setState(() {
      _sections = sections;
      _selectedSection = sections.isNotEmpty ? sections.first : null;
      _loadingSections = false;
    });
  }

  Future<void> _approve() async {
    if (_selectedSection == null) {
      showToast('اختر الحلقة');
      return;
    }
    widget.onProcessing(widget.registration.id);
    try {
      final error =
          await DashboardRegistrationService.supervisorApproveRegistration(
        reg: widget.registration,
        section: _selectedSection!,
        supervisorName: widget.supervisorName,
      );
      if (error != null) {
        showToast(error);
      } else {
        showToast('تمت الموافقة وإضافة الطلب لقائمة الطلاب');
      }
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      widget.onDone();
    }
  }

  Future<void> _reject() async {
    widget.onProcessing(widget.registration.id);
    try {
      await DashboardRegistrationService.rejectRegistration(
        widget.registration.id,
      );
      showToast('تم رفض الطلب');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reg = widget.registration;
    final isProcessing = widget.processingId == reg.id;

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              reg.studentName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Text('الهاتف: ${reg.phone}'),
            Text('تاريخ الميلاد: ${reg.birthday}'),
            Text('الجنس: ${reg.gender}'),
            const SizedBox(height: 12),
            if (_loadingSections)
              const Center(child: CircularProgressIndicator())
            else if (_sections.isEmpty)
              const Text('لا توجد حلقات في هذا الفرع')
            else
              DropdownButtonFormField<String>(
                initialValue: _selectedSection,
                decoration: const InputDecoration(labelText: 'اختر الحلقة'),
                items: _sections
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedSection = v),
              ),
            const SizedBox(height: 16),
            if (isProcessing)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _reject,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      child: const Text('رفض'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _sections.isEmpty ? null : _approve,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00796B),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('موافقة'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
