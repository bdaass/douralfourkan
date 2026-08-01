import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../common_functions.dart';
import '../dashboard_contact_service.dart';
import '../dashboard_registration_service.dart';
import '../responsive_layout.dart';
import 'dashboard_page_layout.dart';
import 'responsive_form_widgets.dart';
import 'web_layout.dart';

class DashboardAdminPanel extends StatelessWidget {
  final VoidCallback onChanged;

  const DashboardAdminPanel({
    super.key,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardFoldableSection(
          title: 'طلبات التسجيل',
          icon: Icons.person_add_outlined,
          initiallyExpanded: false,
          child: StreamBuilder<List<DashboardRegistration>>(
            stream: DashboardRegistrationService.watchPendingRegistrations(),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return _emptyBox(context, 'لا توجد طلبات تسجيل جديدة');
              }
              return Column(
                children: items
                    .map((reg) => _registrationCard(context, reg))
                    .toList(),
              );
            },
          ),
        ),
        SizedBox(height: r.sp(20, desktop: 24)),
        DashboardFoldableSection(
          title: 'رسائل التواصل',
          icon: Icons.mail_outline,
          initiallyExpanded: false,
          child: StreamBuilder<List<DashboardContactMessage>>(
            stream: DashboardContactService.watchMessages(),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return _emptyBox(context, 'لا توجد رسائل تواصل');
              }
              return Column(
                children: items
                    .map((msg) => _contactMessageCard(context, msg))
                    .toList(),
              );
            },
          ),
        ),
        SizedBox(height: r.sp(20, desktop: 24)),
        DashboardFoldableSection(
          title: 'طلبات الفروع والحلقات المرسلة',
          icon: Icons.pending_actions_outlined,
          initiallyExpanded: true,
          child: StreamBuilder<List<DashboardAdminRequest>>(
            stream: DashboardRegistrationService.watchOpenAdminRequests(),
            builder: (context, snapshot) {
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return _emptyBox(context, 'لا توجد طلبات معلّقة');
              }
              return Column(
                children: items.map((req) => _adminRequestStatusCard(context, req)).toList(),
              );
            },
          ),
        ),
        SizedBox(height: r.sp(20, desktop: 24)),
        DashboardFoldableSection(
          title: 'إضافة فرع / حلقة',
          icon: Icons.add_business_outlined,
          initiallyExpanded: false,
          child: _structuralRequestForm(context),
        ),
      ],
    );
  }

  Widget _registrationCard(BuildContext context, DashboardRegistration reg) {
    final r = context.responsive;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(r.sp(14, desktop: 16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reg.studentName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: r.sp(16, desktop: 17),
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _meta(Icons.location_city, reg.branch),
              if (reg.section.isNotEmpty)
                _meta(Icons.groups_outlined, reg.section),
              _meta(Icons.phone_outlined, reg.phone),
              _meta(Icons.cake_outlined, reg.birthday),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _reject(context, reg),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('رفض'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                ),
              ),
              FilledButton.icon(
                onPressed: () => _approve(context, reg),
                icon: const Icon(Icons.check, size: 18),
                label: const Text('إرسال للمشرف'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
      ],
    );
  }

  Future<void> _approve(BuildContext context, DashboardRegistration reg) async {
    final error = await DashboardRegistrationService.approveRegistration(reg);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إرسال الطلب للمشرف للموافقة')),
    );
    onChanged();
  }

  Future<void> _reject(BuildContext context, DashboardRegistration reg) async {
    await DashboardRegistrationService.rejectRegistration(reg.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم رفض الطلب')),
    );
    onChanged();
  }

  Widget _structuralRequestForm(BuildContext context) {
    return const _StructuralRequestForm();
  }

  Widget _contactMessageCard(BuildContext context, DashboardContactMessage msg) {
    final r = context.responsive;
    final date = msg.createdAt != null
        ? DateFormat('yyyy/MM/dd  HH:mm', 'ar').format(msg.createdAt!)
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(r.sp(14, desktop: 16)),
      decoration: BoxDecoration(
        color: msg.read ? Colors.white : AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: msg.read
              ? Colors.grey.shade200
              : AppColors.primary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  msg.name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: r.sp(16, desktop: 17),
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              if (!msg.read)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'جديدة',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
            ],
          ),
          if (date.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(date, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          ],
          const SizedBox(height: 8),
          _meta(Icons.contact_phone_outlined, msg.contact),
          const SizedBox(height: 10),
          Text(
            msg.message,
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: r.sp(14, desktop: 15),
              height: 1.55,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!msg.read)
                TextButton.icon(
                  onPressed: () => DashboardContactService.markRead(msg.id),
                  icon: const Icon(Icons.mark_email_read_outlined, size: 18),
                  label: const Text('تعليم كمقروءة'),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'حذف',
                onPressed: () => DashboardContactService.deleteMessage(msg.id),
                icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyBox(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          message,
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
    );
  }

  Widget _adminRequestStatusCard(BuildContext context, DashboardAdminRequest req) {
    final r = context.responsive;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: EdgeInsets.all(r.sp(14, desktop: 16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              req.typeLabel,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text('الفرع: ${req.branch}'),
            if (req.section != null && req.section!.isNotEmpty)
              Text('الحلقة: ${req.section}'),
            if (req.teacherName != null && req.teacherName!.isNotEmpty)
              Text('المعلم: ${req.teacherName}'),
            if (req.teacherPhone != null && req.teacherPhone!.trim().isNotEmpty)
              Text('الهاتف: ${req.teacherPhone}'),
            if (req.supervisorName != null && req.supervisorName!.isNotEmpty)
              Text('المشرف: ${req.supervisorName}'),
            const SizedBox(height: 8),
            Text(
              req.statusLabel,
              style: TextStyle(
                color: req.status == 'pending_director'
                    ? Colors.deepOrange
                    : AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StructuralRequestForm extends StatefulWidget {
  const _StructuralRequestForm();

  @override
  State<_StructuralRequestForm> createState() => _StructuralRequestFormState();
}

class _StructuralRequestFormState extends State<_StructuralRequestForm> {
  String _type = 'add_branch';
  final _branchCtrl = TextEditingController();
  final _supervisorCtrl = TextEditingController();
  final _sectionCtrl = TextEditingController();
  final _teacherCtrl = TextEditingController();
  final _teacherPhoneCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();
  String? _selectedBranch;
  bool _saving = false;
  List<String> _latestBranches = [];

  @override
  void dispose() {
    _branchCtrl.dispose();
    _supervisorCtrl.dispose();
    _sectionCtrl.dispose();
    _teacherCtrl.dispose();
    _teacherPhoneCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  void _ensureSelectedBranch(List<String> branches) {
    if (branches.isEmpty) {
      _selectedBranch = null;
      return;
    }
    if (_selectedBranch == null || !branches.contains(_selectedBranch)) {
      _selectedBranch = branches.first;
    }
  }

  String? _branchDropdownValue(List<String> branches) {
    if (branches.isEmpty) return null;
    if (_selectedBranch != null && branches.contains(_selectedBranch)) {
      return _selectedBranch;
    }
    return branches.first;
  }

  Future<void> _submit() async {
    if (_type == 'add_branch') {
      final branchName = _branchCtrl.text.trim();
      final supervisorName = _supervisorCtrl.text.trim();
      if (branchName.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اسم الفرع مطلوب')),
        );
        return;
      }
      if (supervisorName.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اسم مشرف الفرع مطلوب')),
        );
        return;
      }
    }

    final branch = _type == 'add_branch'
        ? _branchCtrl.text.trim()
        : (_selectedBranch ?? _branchDropdownValue(_latestBranches) ?? '')
            .trim();

    if (branch.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اسم الفرع مطلوب')),
      );
      return;
    }

    setState(() => _saving = true);
    final error = await DashboardRegistrationService.submitAdminRequest(
      type: _type,
      branch: branch,
      supervisorName:
          _type == 'add_branch' ? _supervisorCtrl.text.trim() : null,
      section: _sectionCtrl.text.trim().isEmpty ? null : _sectionCtrl.text.trim(),
      teacherName:
          _teacherCtrl.text.trim().isEmpty ? null : _teacherCtrl.text.trim(),
      teacherPhone: _teacherPhoneCtrl.text.trim().isEmpty
          ? null
          : _teacherPhoneCtrl.text.trim(),
      details: _detailsCtrl.text.trim().isEmpty ? null : _detailsCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    _branchCtrl.clear();
    _supervisorCtrl.clear();
    _sectionCtrl.clear();
    _teacherCtrl.clear();
    _teacherPhoneCtrl.clear();
    _detailsCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _type == 'add_branch'
              ? 'تم إرسال طلب الفرع للمدير للموافقة'
              : 'تم إرسال طلب الحلقة للمشرف',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: watchBranches(),
      builder: (context, snapshot) {
        final branches = snapshot.data ?? const <String>[];
        _latestBranches = branches;
        _ensureSelectedBranch(branches);
        return _buildForm(context, branches);
      },
    );
  }

  Widget _buildForm(BuildContext context, List<String> branches) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: WebLayout.formScope(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ResponsiveFormDropdown<String>(
              value: _type,
              decoration: const InputDecoration(labelText: 'نوع الطلب'),
              items: const [
                DropdownMenuItem(value: 'add_branch', child: Text('إضافة فرع')),
                DropdownMenuItem(
                  value: 'add_section_with_teacher',
                  child: Text('إضافة حلقة مع معلمها'),
                ),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'add_branch'),
            ),
            const SizedBox(height: 12),
            if (_type == 'add_branch') ...[
              ResponsiveTextField(
                controller: _branchCtrl,
                decoration: const InputDecoration(labelText: 'اسم الفرع الجديد'),
              ),
              const SizedBox(height: 12),
              ResponsiveTextField(
                controller: _supervisorCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم مشرف الفرع',
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'كلمة مرور المشرف الافتراضية هي اسمه، ويمكن تغييرها لاحقاً.',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ]
            else if (branches.isEmpty)
              const Text('لا توجد فروع متاحة. يجب إضافة فرع أولاً.')
            else
              ResponsiveFormDropdown<String>(
                value: _branchDropdownValue(branches),
                decoration: const InputDecoration(labelText: 'الفرع'),
                items: branches
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedBranch = v),
              ),
            if (_type == 'add_section_with_teacher') ...[
              const SizedBox(height: 12),
              ResponsiveTextField(
                controller: _sectionCtrl,
                decoration: const InputDecoration(labelText: 'اسم الحلقة'),
              ),
              const SizedBox(height: 12),
              ResponsiveTextField(
                controller: _teacherCtrl,
                decoration: const InputDecoration(labelText: 'اسم معلم الحلقة'),
              ),
              const SizedBox(height: 12),
              ResponsiveTextField(
                controller: _teacherPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'هاتف المعلم'),
              ),
            ],
            const SizedBox(height: 12),
            ResponsiveTextField(
              controller: _detailsCtrl,
              decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            WebLayout.formAction(
              context,
              child: FilledButton(
                onPressed: _saving ||
                        (_type == 'add_section_with_teacher' && branches.isEmpty)
                    ? null
                    : _submit,
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _type == 'add_branch'
                            ? 'إرسال للمدير'
                            : 'إرسال للمشرف',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
