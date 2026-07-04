import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Uploads a single compressed image per news item.
class NewsImageService {
  static final _picker = ImagePicker();
  static final _storage = FirebaseStorage.instance;

  static String storagePath(String newsId, String fileName) =>
      'news_images/$newsId/$fileName';

  static Future<ImageSource?> askImageSource(BuildContext context) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('من المعرض'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('التقاط صورة'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static Future<Uint8List?> pickAndCompressImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('رفع الصور غير متاح على الويب حالياً');
    }

    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85,
    );
    if (file == null) return null;

    return FlutterImageCompress.compressWithFile(
      file.path,
      minWidth: 1280,
      minHeight: 720,
      quality: 72,
      format: CompressFormat.jpeg,
    );
  }

  static Future<({String url, String path})> uploadImage({
    required String newsId,
    required Uint8List bytes,
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final path = storagePath(newsId, fileName);
    final ref = _storage.ref(path);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    final url = await ref.getDownloadURL();
    return (url: url, path: path);
  }

  static Future<void> deleteImage(String storagePath) async {
    try {
      await _storage.ref(storagePath).delete();
    } catch (_) {}
  }

  static Future<void> deleteNewsFolder(String newsId) async {
    try {
      final folder = _storage.ref('news_images/$newsId');
      final list = await folder.listAll();
      for (final item in list.items) {
        await item.delete();
      }
    } catch (_) {}
  }
}
