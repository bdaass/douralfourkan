import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../app_theme.dart';
import '../widget/web_layout.dart';
import '../common_functions.dart';
import '../dashboard_registration_service.dart';

class DirectorBranchRequestsPage extends StatefulWidget {
  final String directorName;

  const DirectorBranchRequestsPage({
    super.key,
    required this.directorName,
  });

  @override
  State<DirectorBranchRequestsPage> createState() =>
      _DirectorBranchRequestsPageState();
}

class _DirectorBranchRequestsPageState extends State<DirectorBranchRequestsPage> {
  String? _processingId;

  Future<void> _approve(DashboardAdminRequest request) async {
    setState(() => _processingId = request.id);
    try {
      final error = await DashboardRegistrationService.directorApproveBranchRequest(
        request: request,
        directorName: widget.directorName,
      );
      if (error != null) {
        showToast(error);
        return;
      }
      showToast('تم اعتماد الفرع وإضافة المشرف');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  Future<void> _reject(DashboardAdminRequest request) async {
    setState(() => _processingId = request.id);
    try {
      await DashboardRegistrationService.directorRejectBranchRequest(request.id);
      showToast('تم رفض الطلب');
    } catch (e) {
      showToast('خطأ: $e');
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: WebLayout.pageBackground(context),
        appBar: AppBar(
          title: const Text('طلبات إضافة الفروع'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
        body: StreamBuilder<List<DashboardAdminRequest>>(
          stream: DashboardRegistrationService.watchPendingDirectorBranchRequests(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل الطلبات.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final requests = snapshot.data ?? [];
            if (requests.isEmpty) {
              return const Center(
                child: Text(
                  'لا توجد طلبات فروع بانتظار الموافقة',
                  style: TextStyle(fontSize: 16),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final request = requests[index];
                final isProcessing = _processingId == request.id;
                final date = request.requestedAt != null
                    ? DateFormat('yyyy/MM/dd  HH:mm', 'ar')
                        .format(request.requestedAt!)
                    : '';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          request.branch,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        if (date.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            date,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        if (request.supervisorName != null &&
                            request.supervisorName!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'مشرف الفرع: ${request.supervisorName}',
                            style: TextStyle(
                              color: Colors.grey.shade800,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (request.details != null &&
                            request.details!.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            request.details!,
                            style: TextStyle(
                              color: Colors.grey.shade800,
                              height: 1.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (isProcessing)
                          const Center(child: CircularProgressIndicator())
                        else
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _reject(request),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red.shade700,
                                  ),
                                  child: const Text('رفض'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => _approve(request),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                  ),
                                  child: const Text('اعتماد الفرع'),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
