import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

import 'dashboard_content_service.dart';

class BranchImageService {
  static final _picker = ImagePicker();
  static final _storage = FirebaseStorage.instance;

  static String storagePathForKey(String storageKey) =>
      'branch_images/${storageKey}_branch.jpg';

  static Future<String?> pickAndUploadBranchImage({
    required String branchName,
    required ImageSource source,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError('رفع الصور غير متاح على الويب حالياً');
    }

    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final storageKey = DashboardContentService.branchStorageKey(branchName);
    final compressed = await FlutterImageCompress.compressWithFile(
      picked.path,
      minWidth: 1280,
      minHeight: 720,
      quality: 72,
      format: CompressFormat.jpeg,
    );
    if (compressed == null) {
      throw Exception('فشل ضغط الصورة');
    }

    final ref = _storage.ref(storagePathForKey(storageKey));
    await ref.putData(
      compressed,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return ref.getDownloadURL();
  }

  static Future<void> deleteBranchImage(String storageKey) async {
    try {
      await _storage.ref(storagePathForKey(storageKey)).delete();
    } catch (_) {}
  }

  static Future<ImageSource?> askImageSource(dynamic context) async {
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
