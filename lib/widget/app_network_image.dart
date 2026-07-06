import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Network image that loads Firebase Storage files via the SDK on web (avoids CORS).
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
    final trimmed = url.trim();
    return trimmed.contains('firebasestorage.googleapis.com') ||
        trimmed.startsWith('gs://');
  }

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  Uint8List? _memoryBytes;
  bool _useNetworkFallback = false;

  @override
  void initState() {
    super.initState();
    _loadForWeb();
  }

  @override
  void didUpdateWidget(covariant AppNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _memoryBytes = null;
      _useNetworkFallback = false;
      _loadForWeb();
    }
  }

  Future<void> _loadForWeb() async {
    if (!kIsWeb || !AppNetworkImage.isFirebaseStorageUrl(widget.url)) {
      if (mounted) setState(() => _useNetworkFallback = true);
      return;
    }

    try {
      final data = await FirebaseStorage.instance
          .refFromURL(widget.url)
          .getData(4 * 1024 * 1024);
      if (!mounted) return;
      if (data != null) {
        setState(() {
          _memoryBytes = data;
          _useNetworkFallback = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) setState(() => _useNetworkFallback = true);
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

    if (!kIsWeb || _useNetworkFallback) {
      return Image.network(
        widget.url,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return placeholder;
        },
        errorBuilder: (_, __, ___) => error,
      );
    }

    return placeholder;
  }
}
