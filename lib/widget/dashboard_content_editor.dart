import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';

class DashboardContentEditor {
  static Future<bool> confirmDelete(BuildContext context, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  static Future<bool> showHuffazDialog(
    BuildContext context, {
    HuffazEntry? existing,
    List<String> branches = const [],
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => _HuffazEditorDialog(
        existing: existing,
        branches: branches,
      ),
    ).then((value) => value ?? false);
  }

  static Future<bool> showStudentCountDialog(
    BuildContext context, {
    required int currentCount,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => _StudentCountEditorDialog(currentCount: currentCount),
    ).then((value) => value ?? false);
  }

  static Future<bool> showWhoWeAreDialog(
    BuildContext context, {
    required AboutInfo existing,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => _WhoWeAreEditorDialog(existing: existing),
    ).then((value) => value ?? false);
  }

  static Future<bool> showContactDialog(
    BuildContext context, {
    required AboutInfo existing,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => _ContactEditorDialog(existing: existing),
    ).then((value) => value ?? false);
  }

  /// @deprecated Use [showWhoWeAreDialog] or [showContactDialog].
  static Future<bool> showAboutDialog(
    BuildContext context, {
    required AboutInfo existing,
  }) =>
      showWhoWeAreDialog(context, existing: existing);

  static Future<bool> showBranchDialog(
    BuildContext context, {
    required String branchName,
    BranchProfile? existing,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => _BranchEditorDialog(
        branchName: branchName,
        existing: existing,
      ),
    ).then((value) => value ?? false);
  }
}

class _WhoWeAreEditorDialog extends StatefulWidget {
  final AboutInfo existing;

  const _WhoWeAreEditorDialog({required this.existing});

  @override
  State<_WhoWeAreEditorDialog> createState() => _WhoWeAreEditorDialogState();
}

class _WhoWeAreEditorDialogState extends State<_WhoWeAreEditorDialog> {
  late final TextEditingController _instituteTitleCtrl;
  late final TextEditingController _instituteSubtitleCtrl;
  late final TextEditingController _instituteBodyCtrl;
  late final TextEditingController _missionTitleCtrl;
  late final TextEditingController _missionSubtitleCtrl;
  late final TextEditingController _missionBodyCtrl;
  late final TextEditingController _missionPointsCtrl;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _instituteTitleCtrl = TextEditingController(text: e.instituteTitle);
    _instituteSubtitleCtrl = TextEditingController(text: e.instituteSubtitle);
    _instituteBodyCtrl = TextEditingController(text: e.instituteBody);
    _missionTitleCtrl = TextEditingController(text: e.missionTitle);
    _missionSubtitleCtrl = TextEditingController(text: e.missionSubtitle);
    _missionBodyCtrl = TextEditingController(text: e.missionBody);
    _missionPointsCtrl = TextEditingController(text: e.missionPoints.join('\n'));
  }

  @override
  void dispose() {
    _instituteTitleCtrl.dispose();
    _instituteSubtitleCtrl.dispose();
    _instituteBodyCtrl.dispose();
    _missionTitleCtrl.dispose();
    _missionSubtitleCtrl.dispose();
    _missionBodyCtrl.dispose();
    _missionPointsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final points = _missionPointsCtrl.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    setState(() => _saving = true);
    try {
      await DashboardContentService.updateAbout(
        widget.existing.copyWith(
          instituteTitle: _instituteTitleCtrl.text.trim(),
          instituteSubtitle: _instituteSubtitleCtrl.text.trim(),
          instituteBody: _instituteBodyCtrl.text.trim(),
          missionTitle: _missionTitleCtrl.text.trim(),
          missionSubtitle: _missionSubtitleCtrl.text.trim(),
          missionBody: _missionBodyCtrl.text.trim(),
          missionPoints: points.isEmpty ? widget.existing.missionPoints : points,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعديل «من نحن»'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _instituteTitleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان المعهد'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _instituteSubtitleCtrl,
                  decoration: const InputDecoration(labelText: 'العنوان الفرعي'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _instituteBodyCtrl,
                  decoration: const InputDecoration(labelText: 'نص التعريف'),
                  maxLines: 5,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _missionTitleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الرسالة'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _missionSubtitleCtrl,
                  decoration: const InputDecoration(labelText: 'وصف الرسالة'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _missionBodyCtrl,
                  decoration: const InputDecoration(labelText: 'نص الرسالة'),
                  maxLines: 4,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _missionPointsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'نقاط الرسالة (سطر لكل نقطة)',
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('حفظ'),
        ),
      ],
    );
  }
}

class _ContactEditorDialog extends StatefulWidget {
  final AboutInfo existing;

  const _ContactEditorDialog({required this.existing});

  @override
  State<_ContactEditorDialog> createState() => _ContactEditorDialogState();
}

class _ContactEditorDialogState extends State<_ContactEditorDialog> {
  late final TextEditingController _addressController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: widget.existing.address);
    _emailController = TextEditingController(text: widget.existing.email);
    _phoneController = TextEditingController(text: widget.existing.phone);
  }

  @override
  void dispose() {
    _addressController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      await DashboardContentService.updateAbout(
        widget.existing.copyWith(
          address: _addressController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعديل بيانات التواصل'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'العنوان'),
                  maxLines: 2,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'البريد'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'الهاتف'),
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('حفظ'),
        ),
      ],
    );
  }
}

class _StudentCountEditorDialog extends StatefulWidget {
  final int currentCount;

  const _StudentCountEditorDialog({required this.currentCount});

  @override
  State<_StudentCountEditorDialog> createState() =>
      _StudentCountEditorDialogState();
}

class _StudentCountEditorDialogState extends State<_StudentCountEditorDialog> {
  late final TextEditingController _countController;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _countController =
        TextEditingController(text: widget.currentCount.toString());
  }

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final value = int.tryParse(_countController.text.trim());
    if (value == null) return;

    setState(() => _saving = true);
    try {
      await DashboardContentService.updateManualStudentCount(value);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('تعديل عدد الطلاب'),
      content: SizedBox(
        width: 320,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'يُعرض هذا العدد مباشرة في لوحة المعلومات دون إعادة حساب كل الفروع.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _countController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'إجمالي الطلاب',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = int.tryParse(v?.trim() ?? '');
                  if (parsed == null) return 'أدخل رقماً صالحاً';
                  if (parsed < 0) return 'العدد لا يمكن أن يكون سالباً';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('حفظ'),
        ),
      ],
    );
  }
}

class _HuffazEditorDialog extends StatefulWidget {
  final HuffazEntry? existing;
  final List<String> branches;

  const _HuffazEditorDialog({
    this.existing,
    required this.branches,
  });

  @override
  State<_HuffazEditorDialog> createState() => _HuffazEditorDialogState();
}

class _HuffazEditorDialogState extends State<_HuffazEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _yearController;
  late final TextEditingController _branchController;
  late final TextEditingController _teacherController;
  late final TextEditingController _ijazaNoteController;
  final _formKey = GlobalKey<FormState>();
  String? _selectedBranch;
  bool _hasIjaza = false;
  bool _saving = false;

  String _resolveBranch(String? candidate) {
    if (widget.branches.isEmpty) return candidate ?? '';
    if (candidate != null && widget.branches.contains(candidate)) {
      return candidate;
    }
    return widget.branches.first;
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _yearController = TextEditingController(text: existing?.year ?? '');
    _branchController = TextEditingController(text: existing?.branch ?? '');
    _teacherController = TextEditingController(text: existing?.teacher ?? '');
    _ijazaNoteController =
        TextEditingController(text: existing?.ijazaNote ?? '');
    _hasIjaza = existing?.hasIjaza ?? false;
    _selectedBranch = widget.branches.isNotEmpty
        ? _resolveBranch(
            existing?.branch.isNotEmpty == true ? existing!.branch : null,
          )
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _yearController.dispose();
    _branchController.dispose();
    _teacherController.dispose();
    _ijazaNoteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;

    final branch = widget.branches.isNotEmpty
        ? _selectedBranch!
        : _branchController.text.trim();
    final teacher = _teacherController.text.trim();
    final ijazaNote = _hasIjaza ? _ijazaNoteController.text.trim() : '';

    setState(() => _saving = true);
    try {
      if (widget.existing?.id != null) {
        await DashboardContentService.updateHuffaz(
          widget.existing!.id!,
          name: _nameController.text.trim(),
          year: _yearController.text.trim(),
          branch: branch,
          teacher: teacher,
          hasIjaza: _hasIjaza,
          ijazaNote: ijazaNote,
        );
      } else {
        await DashboardContentService.addHuffaz(
          name: _nameController.text.trim(),
          year: _yearController.text.trim(),
          branch: branch,
          teacher: teacher,
          hasIjaza: _hasIjaza,
          ijazaNote: ijazaNote,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'إضافة حافظ/حافظة' : 'تعديل بيانات الحافظ',
      ),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'الاسم'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'أدخل الاسم' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _yearController,
                  decoration: const InputDecoration(labelText: 'السنة'),
                  keyboardType: TextInputType.number,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'أدخل السنة' : null,
                ),
                const SizedBox(height: 12),
                if (widget.branches.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: _selectedBranch,
                    decoration: const InputDecoration(labelText: 'الفرع'),
                    items: widget.branches
                        .map(
                          (b) => DropdownMenuItem(value: b, child: Text(b)),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _selectedBranch = v),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'اختر الفرع' : null,
                  )
                else
                  TextFormField(
                    controller: _branchController,
                    decoration: const InputDecoration(labelText: 'الفرع'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'أدخل الفرع'
                        : null,
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _teacherController,
                  decoration: const InputDecoration(labelText: 'المقرئ'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'أدخل اسم المقرئ' : null,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('حاصل على إجازة'),
                  value: _hasIjaza,
                  activeColor: AppColors.primary,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _hasIjaza = value),
                ),
                if (_hasIjaza) ...[
                  TextFormField(
                    controller: _ijazaNoteController,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظة مميزة عن الإجازة',
                      hintText: 'مثال: إجازة برواية حفص عن عاصم',
                    ),
                    maxLines: 2,
                    validator: (v) {
                      if (!_hasIjaza) return null;
                      if (v == null || v.trim().isEmpty) {
                        return 'أدخل ملاحظة الإجازة';
                      }
                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('حفظ'),
        ),
      ],
    );
  }
}

class _BranchEditorDialog extends StatefulWidget {
  final String branchName;
  final BranchProfile? existing;

  const _BranchEditorDialog({
    required this.branchName,
    this.existing,
  });

  @override
  State<_BranchEditorDialog> createState() => _BranchEditorDialogState();
}

class _BranchEditorDialogState extends State<_BranchEditorDialog> {
  late final BranchProfile _profile;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _mapsUrlCtrl;
  late final TextEditingController _descCtrl;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.existing ?? BranchProfile.fallback(widget.branchName);
    _locationCtrl = TextEditingController(text: _profile.location);
    _phoneCtrl = TextEditingController(text: _profile.phone);
    _emailCtrl = TextEditingController(text: _profile.email);
    _mapsUrlCtrl = TextEditingController(text: _profile.mapsUrl ?? '');
    _descCtrl = TextEditingController(text: _profile.description ?? '');
  }

  @override
  void dispose() {
    _locationCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _mapsUrlCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;

    setState(() => _saving = true);
    try {
      await DashboardContentService.saveBranchProfile(
        widget.branchName,
        location: _locationCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        storageKey: _profile.storageKey,
        imageUrl: _profile.imageUrl,
        mapsUrl: _mapsUrlCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('تعديل بيانات ${widget.branchName}'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _locationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'العنوان / الموقع',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'مطلوب' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _mapsUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'رابط خرائط جوجل (اختياري)',
                    hintText: 'https://maps.google.com/...',
                  ),
                  keyboardType: TextInputType.url,
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return null;
                    final uri = Uri.tryParse(value);
                    if (uri == null || !uri.hasScheme) {
                      return 'أدخل رابطًا صالحًا يبدأ بـ http';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'الهاتف'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'البريد'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(labelText: 'وصف الفرع'),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('حفظ'),
        ),
      ],
    );
  }
}
