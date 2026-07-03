import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_registration_service.dart';
import '../responsive_layout.dart';
import 'dashboard_page_layout.dart';

class DashboardAdminPanel extends StatelessWidget {
  final List<String> branches;
  final VoidCallback onChanged;

  const DashboardAdminPanel({
    super.key,
    required this.branches,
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
          title: 'إضافة فرع / حلقة / معلم',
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _reject(context, reg),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('رفض'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _approve(context, reg),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('إرسال للمشرف'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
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
  return _StructuralRequestForm(branches: branches);
  }

  Widget _emptyBox(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Center(
        child: Text(
          message,
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ),
    );
  }
}

class _StructuralRequestForm extends StatefulWidget {
  final List<String> branches;

  const _StructuralRequestForm({required this.branches});

  @override
  State<_StructuralRequestForm> createState() => _StructuralRequestFormState();
}

class _StructuralRequestFormState extends State<_StructuralRequestForm> {
  String _type = 'add_branch';
  final _branchCtrl = TextEditingController();
  final _sectionCtrl = TextEditingController();
  final _teacherCtrl = TextEditingController();
  final _detailsCtrl = TextEditingController();
  String? _selectedBranch;
  bool _saving = false;

  @override
  void dispose() {
    _branchCtrl.dispose();
    _sectionCtrl.dispose();
    _teacherCtrl.dispose();
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final branch = _type == 'add_branch'
        ? _branchCtrl.text.trim()
        : (_selectedBranch ?? _branchCtrl.text.trim());

    setState(() => _saving = true);
    final error = await DashboardRegistrationService.submitAdminRequest(
      type: _type,
      branch: branch,
      section: _sectionCtrl.text.trim().isEmpty ? null : _sectionCtrl.text.trim(),
      teacherName:
          _teacherCtrl.text.trim().isEmpty ? null : _teacherCtrl.text.trim(),
      details: _detailsCtrl.text.trim().isEmpty ? null : _detailsCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    _branchCtrl.clear();
    _sectionCtrl.clear();
    _teacherCtrl.clear();
    _detailsCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم إرسال الطلب للمشرف')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            value: _type,
            decoration: const InputDecoration(labelText: 'نوع الطلب'),
            items: const [
              DropdownMenuItem(value: 'add_branch', child: Text('إضافة فرع')),
              DropdownMenuItem(value: 'add_section', child: Text('إضافة حلقة')),
              DropdownMenuItem(value: 'add_teacher', child: Text('إضافة معلم')),
            ],
            onChanged: (v) => setState(() => _type = v ?? 'add_branch'),
          ),
          const SizedBox(height: 12),
          if (_type == 'add_branch')
            TextField(
              controller: _branchCtrl,
              decoration: const InputDecoration(labelText: 'اسم الفرع الجديد'),
            )
          else
            DropdownButtonFormField<String>(
              value: _selectedBranch ?? (widget.branches.isNotEmpty ? widget.branches.first : null),
              decoration: const InputDecoration(labelText: 'الفرع'),
              items: widget.branches
                  .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedBranch = v),
            ),
          if (_type == 'add_section' || _type == 'add_teacher') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _sectionCtrl,
              decoration: const InputDecoration(labelText: 'اسم الحلقة'),
            ),
          ],
          if (_type == 'add_teacher') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _teacherCtrl,
              decoration: const InputDecoration(labelText: 'اسم المعلم'),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _detailsCtrl,
            decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _submit,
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
                : const Text('إرسال للمشرف'),
          ),
        ],
      ),
    );
  }
}
