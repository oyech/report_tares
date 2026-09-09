import 'dart:convert';
import 'dart:io' as io;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:report_tares/services/imagekit_service.dart';

/// Widget gambar universal yang aman dijalankan di Web, Mobile, dan Desktop
class AppImage extends StatefulWidget {
  final String path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? errorPlaceholder;

  const AppImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.errorPlaceholder,
  });

  @override
  State<AppImage> createState() => _AppImageState();
}

class _AppImageState extends State<AppImage> {
  Uint8List? _bytes;
  String get path => widget.path;
  BoxFit get fit => widget.fit;
  double? get width => widget.width;
  double? get height => widget.height;
  Widget? get errorPlaceholder => widget.errorPlaceholder;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(AppImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != path) _decode();
  }

  void _decode() {
    _bytes = null;
    if (!path.startsWith('data:')) return;
    try {
      _bytes = base64Decode(path.substring(path.indexOf(',') + 1));
    } catch (_) {
      // Invalid images use the same placeholder as network/file failures.
    }
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = width != null && width!.isFinite && width! > 0
        ? (width! * pixelRatio).ceil()
        : null;
    if (path.isEmpty) {
      return _buildErrorWidget();
    }

    // 1. Base64 Data URL (e.g. data:image/jpeg;base64,...)
    if (path.startsWith('data:')) {
      try {
        final bytes = _bytes;
        if (bytes == null) return _buildErrorWidget();
        return Image.memory(
          bytes,
          cacheWidth: cacheWidth,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
        );
      } catch (e) {
        return _buildErrorWidget();
      }
    }

    // 2. HTTP / HTTPS URLs, persisted in the device disk cache.
    if (path.startsWith('http://') || path.startsWith('https://')) {
      // Use ImageKit transformations for ImageKit URLs to optimize loading
      String imageUrl = path;
      if (ImageKitService.isImageKitUrl(path)) {
        imageUrl = ImageKitService.getTransformedUrl(
          path,
          width: cacheWidth,
          height: height != null && height!.isFinite && height! > 0
              ? (height! * pixelRatio).ceil()
              : null,
          quality: 80,
        );
      }

      return CachedNetworkImage(
        imageUrl: imageUrl,
        memCacheWidth: cacheWidth,
        fit: fit,
        width: width,
        height: height,
        errorWidget: (context, url, error) => _buildErrorWidget(),
        placeholder: (context, url) => Container(
          width: width,
          height: height,
          color: Colors.grey[200],
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    // Blob URLs are temporary browser resources and cannot use disk caching.
    if (path.startsWith('blob:')) {
      return Image.network(
        path,
        cacheWidth: cacheWidth,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
      );
    }

    // 3. Local File Path (Only on Native platforms)
    if (!kIsWeb) {
      try {
        return Image.file(
          io.File(path),
          cacheWidth: cacheWidth,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (context, error, stackTrace) => _buildErrorWidget(),
        );
      } catch (e) {
        return _buildErrorWidget();
      }
    }

    // Fallback on Web if somehow a local path is passed
    return _buildErrorWidget();
  }

  Widget _buildErrorWidget() {
    if (errorPlaceholder != null) return errorPlaceholder!;
    return Container(
      width: width,
      height: height,
      color: Colors.grey[200],
      child: const Center(
        child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 28),
      ),
    );
  }
}
