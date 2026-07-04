import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../dashboard_content_service.dart';
import '../news_image_service.dart';
import '../responsive_layout.dart';

/// Full-page editor — avoids dialog/controller dispose crashes.
class NewsEditorPage extends StatefulWidget {
  final NewsItem? existing;

  const NewsEditorPage({super.key, this.existing});

  @override
  State<NewsEditorPage> createState() => _NewsEditorPageState();
}

class _NewsEditorPageState extends State<NewsEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late final TextEditingController _dateController;

  String? _imageUrl;
  String? _storagePath;
  Uint8List? _pendingBytes;
  bool _removeImage = false;
  bool _saving = false;

  bool get _isEdit => widget.existing?.id != null;
  bool get _hasImage =>
      !_removeImage && (_pendingBytes != null || (_imageUrl?.isNotEmpty ?? false));

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _bodyController = TextEditingController(text: existing?.body ?? '');
    _dateController = TextEditingController(
      text: existing?.date ??
          DateTime.now().toIso8601String().split('T').first,
    );
    _imageUrl = existing?.imageUrl;
    _storagePath = existing?.imageStoragePath;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await NewsImageService.askImageSource(context);
    if (source == null || !mounted) return;

    setState(() => _saving = true);
    try {
      final bytes = await NewsImageService.pickAndCompressImage(source: source);
      if (!mounted) return;
      if (bytes != null) {
        setState(() {
          _pendingBytes = bytes;
          _removeImage = false;
        });
      }
    } catch (e) {
      _showError('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _clearImage() {
    setState(() {
      _pendingBytes = null;
      _imageUrl = null;
      _removeImage = true;
    });
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final title = _titleController.text.trim();
      final body = _bodyController.text.trim();
      final date = _dateController.text.trim();

      final newsId = widget.existing?.id ??
          await DashboardContentService.addNews(
            title: title,
            body: body,
            date: date,
          );

      String? finalUrl = _removeImage ? null : _imageUrl;
      String? finalPath = _removeImage ? null : _storagePath;

      if (_pendingBytes != null) {
        if (_storagePath != null) {
          await NewsImageService.deleteImage(_storagePath!);
        }
        final uploaded = await NewsImageService.uploadImage(
          newsId: newsId,
          bytes: _pendingBytes!,
        );
        finalUrl = uploaded.url;
        finalPath = uploaded.path;
      } else if (_removeImage && _storagePath != null) {
        await NewsImageService.deleteImage(_storagePath!);
      }

      await DashboardContentService.updateNews(
        newsId,
        title: title,
        body: body,
        date: date,
        imageUrl: finalUrl,
        imageStoragePath: finalPath,
        clearImage: _removeImage && _pendingBytes == null,
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('تعذر الحفظ: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(_isEdit ? 'تعديل الخبر' : 'خبر جديد'),
          actions: [
            TextButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'حفظ',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.all(r.sp(20, desktop: 28)),
            children: [
              _ImagePickerCard(
                hasImage: _hasImage,
                saving: _saving,
                networkUrl: _removeImage ? null : _imageUrl,
                pendingBytes: _pendingBytes,
                onPick: kIsWeb ? null : _pickImage,
                onClear: _hasImage && !_saving ? _clearImage : null,
              ),
              SizedBox(height: r.sp(20, desktop: 24)),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'العنوان',
                  prefixIcon: Icon(Icons.title_outlined),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'أدخل العنوان' : null,
              ),
              SizedBox(height: r.sp(16, desktop: 20)),
              TextFormField(
                controller: _dateController,
                decoration: const InputDecoration(
                  labelText: 'التاريخ',
                  hintText: 'YYYY-MM-DD',
                  prefixIcon: Icon(Icons.event_outlined),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'أدخل التاريخ' : null,
              ),
              SizedBox(height: r.sp(16, desktop: 20)),
              TextFormField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: 'الوصف',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
                maxLines: 8,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'أدخل الوصف' : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePickerCard extends StatelessWidget {
  final bool hasImage;
  final bool saving;
  final String? networkUrl;
  final Uint8List? pendingBytes;
  final VoidCallback? onPick;
  final VoidCallback? onClear;

  const _ImagePickerCard({
    required this.hasImage,
    required this.saving,
    this.networkUrl,
    this.pendingBytes,
    this.onPick,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final r = context.responsive;

    return Material(
      elevation: 0,
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: saving ? null : onPick,
        child: Container(
          height: r.sp(200, desktop: 240),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: hasImage
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    if (pendingBytes != null)
                      Image.memory(pendingBytes!, fit: BoxFit.cover)
                    else if (networkUrl != null)
                      Image.network(
                        networkUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _emptyState(),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.5),
                          ],
                        ),
                      ),
                    ),
                    if (onClear != null)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: IconButton.filledTonal(
                          onPressed: onClear,
                          icon: const Icon(Icons.close, size: 20),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 12,
                      right: 12,
                      left: 12,
                      child: Text(
                        'صورة واحدة — اضغط للتغيير',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.95),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                )
              : _emptyState(),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 48,
            color: AppColors.primary.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 8),
          Text(
            onPick == null ? 'الصور غير متاحة على الويب' : 'إضافة صورة (اختياري)',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
