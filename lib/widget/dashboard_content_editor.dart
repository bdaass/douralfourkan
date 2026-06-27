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
    String? selectedBranch = existing?.branch.isNotEmpty == true
        ? existing!.branch
        : (branches.isNotEmpty ? branches.first : null);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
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
                      onChanged: (v) => selectedBranch = v,
                      validator: (v) =>
                          v == null || v.isEmpty ? 'اختر الفرع' : null,
                    )
                  else
                    TextFormField(
                      controller: branchController,
                      decoration: const InputDecoration(labelText: 'الفرع'),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'أدخل الفرع' : null,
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
    );

    nameController.dispose();
    yearController.dispose();
    branchController.dispose();
    return saved ?? false;
  }

  static Future<bool> showNewsDialog(
    BuildContext context, {
    NewsItem? existing,
  }) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final bodyController = TextEditingController(text: existing?.body ?? '');
    final dateController = TextEditingController(
      text: existing?.date ?? DateTime.now().toIso8601String().split('T').first,
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'إضافة خبر' : 'تعديل الخبر'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'العنوان'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'أدخل العنوان' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: dateController,
                    decoration: const InputDecoration(
                      labelText: 'التاريخ (YYYY-MM-DD)',
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'أدخل التاريخ' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bodyController,
                    decoration: const InputDecoration(labelText: 'النص'),
                    maxLines: 4,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'أدخل النص' : null,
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
                if (existing?.id != null) {
                  await DashboardContentService.updateNews(
                    existing!.id!,
                    title: titleController.text.trim(),
                    body: bodyController.text.trim(),
                    date: dateController.text.trim(),
                  );
                } else {
                  await DashboardContentService.addNews(
                    title: titleController.text.trim(),
                    body: bodyController.text.trim(),
                    date: dateController.text.trim(),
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
    );

    titleController.dispose();
    bodyController.dispose();
    dateController.dispose();
    return saved ?? false;
  }
}
