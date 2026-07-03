import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class NewsImageService {
  static final _picker = ImagePicker();
  static final _storage = FirebaseStorage.instance;

  static String storagePath(String newsId, String fileName) =>
      'news_images/$newsId/$fileName';

  static Future<({List<String> urls, List<String> paths})> pickAndUploadNewsImages({
    required String newsId,
    ImageSource source = ImageSource.gallery,
    bool allowMultiple = true,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('رفع الصور غير متاح على الويب حالياً');
    }

    final List<XFile> picked;
    if (allowMultiple && source == ImageSource.gallery) {
      picked = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
    } else {
      final single = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
      picked = single == null ? [] : [single];
    }
    if (picked.isEmpty) return (urls: <String>[], paths: <String>[]);

    final urls = <String>[];
    final paths = <String>[];
    for (var i = 0; i < picked.length; i++) {
      final compressed = await FlutterImageCompress.compressWithFile(
        picked[i].path,
        minWidth: 1280,
        minHeight: 720,
        quality: 72,
        format: CompressFormat.jpeg,
      );
      if (compressed == null) continue;

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      final path = storagePath(newsId, fileName);
      final ref = _storage.ref(path);
      await ref.putData(
        compressed,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      urls.add(await ref.getDownloadURL());
      paths.add(path);
    }
    return (urls: urls, paths: paths);
  }

  static Future<void> deleteNewsImages(List<String> storagePaths) async {
    for (final path in storagePaths) {
      try {
        await _storage.ref(path).delete();
      } catch (_) {}
    }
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

  static Future<ImageSource?> askImageSource(BuildContext context) async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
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
          ],
        ),
      ),
    );
  }
}
