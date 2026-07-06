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
  }) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final yearController = TextEditingController(text: existing?.year ?? '');
    final branchController = TextEditingController(text: existing?.branch ?? '');
    final formKey = GlobalKey<FormState>();

    String resolveBranch(String? candidate) {
      if (branches.isEmpty) return candidate ?? '';
      if (candidate != null && branches.contains(candidate)) return candidate;
      return branches.first;
    }

    var selectedBranch = branches.isNotEmpty
        ? resolveBranch(
            existing?.branch.isNotEmpty == true ? existing!.branch : null,
          )
        : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'إضافة حافظ/حافظة' : 'تعديل بيانات الحافظ'),
          content: SizedBox(
            width: 360,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'الاسم'),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'أدخل الاسم' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: yearController,
                      decoration: const InputDecoration(labelText: 'السنة'),
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'أدخل السنة' : null,
                    ),
                    const SizedBox(height: 12),
                    if (branches.isNotEmpty)
                      DropdownButtonFormField<String>(
                        value: selectedBranch,
                        decoration: const InputDecoration(labelText: 'الفرع'),
                        items: branches
                            .map(
                              (b) => DropdownMenuItem(value: b, child: Text(b)),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setDialogState(() => selectedBranch = v),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'اختر الفرع' : null,
                      )
                    else
                      TextFormField(
                        controller: branchController,
                        decoration: const InputDecoration(labelText: 'الفرع'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'أدخل الفرع'
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final branch = branches.isNotEmpty
                    ? selectedBranch!
                    : branchController.text.trim();
                try {
                  if (existing?.id != null) {
                    await DashboardContentService.updateHuffaz(
                      existing!.id!,
                      name: nameController.text.trim(),
                      year: yearController.text.trim(),
                      branch: branch,
                    );
                  } else {
                    await DashboardContentService.addHuffaz(
                      name: nameController.text.trim(),
                      year: yearController.text.trim(),
                      branch: branch,
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text('خطأ: $e')),
                    );
                  }
                }
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    yearController.dispose();
    branchController.dispose();
    return saved ?? false;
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
  }) async {
    final profile = existing ?? BranchProfile.fallback(branchName);
    final locationCtrl = TextEditingController(text: profile.location);
    final phoneCtrl = TextEditingController(text: profile.phone);
    final emailCtrl = TextEditingController(text: profile.email);
    final latCtrl = TextEditingController(
      text: profile.latitude?.toString() ?? '',
    );
    final lngCtrl = TextEditingController(
      text: profile.longitude?.toString() ?? '',
    );
    final descCtrl = TextEditingController(text: profile.description ?? '');
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تعديل بيانات $branchName'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(labelText: 'العنوان / الموقع'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: latCtrl,
                    decoration: const InputDecoration(
                      labelText: 'خط العرض (اختياري للخرائط)',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: lngCtrl,
                    decoration: const InputDecoration(
                      labelText: 'خط الطول (اختياري للخرائط)',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'الهاتف'),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(labelText: 'البريد'),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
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
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await DashboardContentService.saveBranchProfile(
                  branchName,
                  location: locationCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  storageKey: profile.storageKey,
                  imageUrl: profile.imageUrl,
                  latitude: double.tryParse(latCtrl.text.trim()),
                  longitude: double.tryParse(lngCtrl.text.trim()),
                );
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text('خطأ: $e')),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    locationCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    latCtrl.dispose();
    lngCtrl.dispose();
    descCtrl.dispose();
    return saved ?? false;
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
