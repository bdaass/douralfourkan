import 'dart:async';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Network image with reliable Firebase Storage loading on Flutter web.
class AppNetworkImage extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? placeholder;
  final Widget? errorWidget;

  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  static bool isFirebaseStorageUrl(String url) {
    final trimmed = url.trim().toLowerCase();
    return trimmed.contains('firebasestorage.googleapis.com') ||
        trimmed.contains('firebasestorage.app') ||
        trimmed.startsWith('gs://');
  }

  static Reference? storageRefForUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;

    try {
      return FirebaseStorage.instance.refFromURL(trimmed);
    } catch (_) {}

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    if (uri.host.contains('firebasestorage.googleapis.com')) {
      final segments = uri.pathSegments;
      final objectIndex = segments.indexOf('o');
      if (objectIndex != -1 && objectIndex + 1 < segments.length) {
        final encodedPath = segments.sublist(objectIndex + 1).join('/');
        final path = Uri.decodeFull(encodedPath.split('?').first);
        if (path.isNotEmpty) {
          return FirebaseStorage.instance.ref(path);
        }
      }
    }

    return null;
  }

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  Uint8List? _memoryBytes;

  @override
  void initState() {
    super.initState();
    _loadFirebaseBytes();
  }

  @override
  void didUpdateWidget(covariant AppNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _memoryBytes = null;
      _loadFirebaseBytes();
    }
  }

  Future<void> _loadFirebaseBytes() async {
    if (!kIsWeb || !AppNetworkImage.isFirebaseStorageUrl(widget.url)) return;

    final ref = AppNetworkImage.storageRefForUrl(widget.url);
    if (ref == null) return;

    try {
      final data = await ref
          .getData(8 * 1024 * 1024)
          .timeout(const Duration(seconds: 20));
      if (!mounted || data == null) return;
      setState(() => _memoryBytes = data);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = widget.placeholder ??
        const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
    final error = widget.errorWidget ??
        const Center(
          child: Icon(Icons.broken_image_outlined, color: Colors.white54),
        );

    if (_memoryBytes != null) {
      return Image.memory(
        _memoryBytes!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
      );
    }

    return Image.network(
      widget.url,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      gaplessPlayback: true,
      webHtmlElementStrategy: kIsWeb
          ? WebHtmlElementStrategy.prefer
          : WebHtmlElementStrategy.never,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return placeholder;
      },
      errorBuilder: (_, __, ___) => error,
    );
  }
}
