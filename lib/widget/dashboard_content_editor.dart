import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../news_image_service.dart';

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
    var imageUrls = List<String>.from(existing?.imageUrls ?? []);
    var storagePaths = List<String>.from(existing?.imageStoragePaths ?? []);
    var uploading = false;
    String? draftNewsId = existing?.id;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'إضافة خبر' : 'تعديل الخبر'),
          content: SizedBox(
            width: 420,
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
                    if (!kIsWeb) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: uploading
                            ? null
                            : () async {
                                final source =
                                    await NewsImageService.askImageSource(ctx);
                                if (source == null) return;
                                setDialogState(() => uploading = true);
                                try {
                                  draftNewsId ??= await DashboardContentService.addNews(
                                    title: titleController.text.trim().isEmpty
                                        ? 'مسودة'
                                        : titleController.text.trim(),
                                    body: bodyController.text.trim().isEmpty
                                        ? ' '
                                        : bodyController.text.trim(),
                                    date: dateController.text.trim().isEmpty
                                        ? DateTime.now()
                                            .toIso8601String()
                                            .split('T')
                                            .first
                                        : dateController.text.trim(),
                                  );
                                  final uploaded =
                                      await NewsImageService.pickAndUploadNewsImages(
                                    newsId: draftNewsId!,
                                    source: source,
                                    allowMultiple: source == ImageSource.gallery,
                                  );
                                  imageUrls = [...imageUrls, ...uploaded.urls];
                                  storagePaths = [
                                    ...storagePaths,
                                    ...uploaded.paths,
                                  ];
                                  await DashboardContentService.updateNews(
                                    draftNewsId!,
                                    title: titleController.text.trim().isEmpty
                                        ? 'مسودة'
                                        : titleController.text.trim(),
                                    body: bodyController.text.trim().isEmpty
                                        ? ' '
                                        : bodyController.text.trim(),
                                    date: dateController.text.trim().isEmpty
                                        ? DateTime.now()
                                            .toIso8601String()
                                            .split('T')
                                            .first
                                        : dateController.text.trim(),
                                    imageUrls: imageUrls,
                                    imageStoragePaths: storagePaths,
                                  );
                                } catch (e) {
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text('خطأ: $e')),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setDialogState(() => uploading = false);
                                  }
                                }
                              },
                        icon: uploading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('إضافة صور'),
                      ),
                    ],
                    if (imageUrls.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 80,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: imageUrls.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  imageUrls[i],
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 0,
                                left: 0,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.red,
                                    size: 18,
                                  ),
                                  onPressed: () async {
                                    if (i < storagePaths.length) {
                                      await NewsImageService.deleteNewsImages(
                                        [storagePaths[i]],
                                      );
                                    }
                                    setDialogState(() {
                                      imageUrls = List.from(imageUrls)
                                        ..removeAt(i);
                                      if (i < storagePaths.length) {
                                        storagePaths = List.from(storagePaths)
                                          ..removeAt(i);
                                      }
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
              onPressed: uploading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      try {
                        if (draftNewsId != null) {
                          await DashboardContentService.updateNews(
                            draftNewsId!,
                            title: titleController.text.trim(),
                            body: bodyController.text.trim(),
                            date: dateController.text.trim(),
                            imageUrls: imageUrls,
                            imageStoragePaths: storagePaths,
                          );
                        } else {
                          await DashboardContentService.addNews(
                            title: titleController.text.trim(),
                            body: bodyController.text.trim(),
                            date: dateController.text.trim(),
                            imageUrls: imageUrls,
                            imageStoragePaths: storagePaths,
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

    titleController.dispose();
    bodyController.dispose();
    dateController.dispose();
    return saved ?? false;
  }

  static Future<bool> showAboutDialog(
    BuildContext context, {
    required AboutInfo existing,
  }) async {
    final titleController = TextEditingController(text: existing.title);
    final descController = TextEditingController(text: existing.description);
    final emailController = TextEditingController(text: existing.email);
    final phoneController = TextEditingController(text: existing.phone);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل «من نحن»'),
        content: SizedBox(
          width: 420,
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
                        v == null || v.trim().isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descController,
                    decoration: const InputDecoration(labelText: 'الوصف'),
                    maxLines: 5,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'البريد'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'مطلوب' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(labelText: 'الهاتف'),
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
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await DashboardContentService.updateAbout(
                  AboutInfo(
                    title: titleController.text.trim(),
                    description: descController.text.trim(),
                    email: emailController.text.trim(),
                    phone: phoneController.text.trim(),
                  ),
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

    titleController.dispose();
    descController.dispose();
    emailController.dispose();
    phoneController.dispose();
    return saved ?? false;
  }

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
