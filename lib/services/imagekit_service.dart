import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image/image.dart' as img;
import 'package:report_tares/config/imagekit_config.dart';
import 'package:uuid/uuid.dart';
import 'package:logging/logging.dart';

// Top-level function for compute() — must be outside class
Uint8List _compressInIsolate(_CompressParams params) {
  img.Image? image = img.decodeImage(params.bytes);
  if (image == null) return params.bytes;
  if (image.width > params.maxWidth || image.height > params.maxHeight) {
    image = img.copyResize(
      image,
      width: params.maxWidth,
      height: params.maxHeight,
      maintainAspect: true,
    );
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: params.quality));
}

class _CompressParams {
  final Uint8List bytes;
  final int maxWidth;
  final int maxHeight;
  final int quality;
  const _CompressParams(
      this.bytes, this.maxWidth, this.maxHeight, this.quality);
}

class ImageKitService {
  static final _uuid = const Uuid();
  static final _logger = Logger('ImageKitService');

  /// Compress image in a background isolate (non-blocking)
  static Future<Uint8List> compressImage(
    Uint8List imageBytes, {
    int maxWidth = 1280,
    int maxHeight = 1280,
    int quality = 80,
  }) async {
    try {
      _logger.info(
          'Compressing image in isolate (max: ${maxWidth}x$maxHeight, quality: $quality)');
      final compressed = await compute(
        _compressInIsolate,
        _CompressParams(imageBytes, maxWidth, maxHeight, quality),
      );
      _logger.info(
          'Compressed: ${imageBytes.length} → ${compressed.length} bytes');
      return compressed;
    } catch (e) {
      _logger.warning('Compression failed: $e, returning original');
      return imageBytes;
    }
  }

  /// Generate signature for ImageKit upload authentication
  static Future<Map<String, String>> _generateAuthParameters() async {
    if (!ImageKitConfig.hasPrivateKey) {
      throw Exception('Private key ImageKit belum dikonfigurasi');
    }

    final token = _uuid.v4();
    final expire = (DateTime.now()
                .toUtc()
                .add(const Duration(minutes: 30))
                .millisecondsSinceEpoch ~/
            1000)
        .toString();
    final hmac = crypto.Hmac(
      crypto.sha1,
      utf8.encode(ImageKitConfig.privateKey),
    );
    final signature = hmac.convert(utf8.encode('$token$expire')).toString();
    return {'token': token, 'expire': expire, 'signature': signature};
  }

  /// Upload an image to ImageKit.io
  /// Returns the URL of the uploaded image
  static Future<String> uploadImage({
    required String fileName,
    required Uint8List fileBytes,
    String? mimeType,
    bool compress = true,
    int maxWidth = 1920,
    int maxHeight = 1920,
    int quality = 85,
  }) async {
    if (!ImageKitConfig.isConfigured) {
      _logger.warning('ImageKit is not configured');
      throw Exception('ImageKit is not configured');
    }

    Uint8List finalBytes = fileBytes;

    // Compress image if requested and it's a JPEG/PNG
    if (compress &&
        (mimeType?.contains('jpeg') == true ||
            mimeType?.contains('jpg') == true ||
            mimeType?.contains('png') == true)) {
      try {
        finalBytes = await compressImage(
          fileBytes,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
          quality: quality,
        );
      } catch (e) {
        _logger.warning('Compression failed, using original: $e');
      }
    }

    _logger.info(
        'Starting ImageKit upload: $fileName (${finalBytes.length} bytes)');

    // Generate unique filename to avoid conflicts
    final uniqueFileName = '${_uuid.v4()}_$fileName';

    // Generate authentication parameters
    final authParams = await _generateAuthParameters();

    // Use the correct ImageKit upload endpoint format
    final uri = Uri.parse('https://upload.imagekit.io/api/v1/files/upload');

    _logger.info('Uploading to: $uri');
    _logger.info('Public key: ${ImageKitConfig.publicKey}');

    final request = http.MultipartRequest('POST', uri)
      ..fields['fileName'] = uniqueFileName
      ..fields['publicKey'] = ImageKitConfig.publicKey
      ..fields['token'] = authParams['token']!
      ..fields['expire'] = authParams['expire']!
      ..fields['signature'] = authParams['signature']!
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          finalBytes,
          filename: uniqueFileName,
          contentType: mimeType != null
              ? MediaType.parse(mimeType)
              : MediaType.parse('image/jpeg'),
        ),
      );

    try {
      _logger.info('Sending upload request...');
      final response = await request.send();

      _logger.info('Response status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = await response.stream.bytesToString();
        _logger.info('Response body: $responseBody');
        final jsonData = jsonDecode(responseBody);

        if (jsonData['url'] != null) {
          _logger.info('Upload successful: ${jsonData['url']}');
          return jsonData['url'] as String;
        } else {
          _logger.warning('No URL in response: $jsonData');
          throw Exception('No URL returned from ImageKit');
        }
      } else {
        final errorBody = await response.stream.bytesToString();
        _logger.severe('Upload failed: ${response.statusCode} - $errorBody');
        throw Exception(
            'ImageKit upload failed: ${response.statusCode} - $errorBody');
      }
    } catch (e) {
      _logger.severe('Upload error: $e');
      throw Exception('Failed to upload image to ImageKit: $e');
    }
  }

  /// Upload a base64 data URL to ImageKit.io
  /// Returns the URL of the uploaded image
  static Future<String> uploadBase64Image(
    String base64DataUrl, {
    bool compress = true,
    int maxWidth = 1920,
    int maxHeight = 1920,
    int quality = 85,
  }) async {
    try {
      // Parse the data URL
      final commaIndex = base64DataUrl.indexOf(',');
      if (commaIndex == -1) {
        throw Exception('Invalid base64 data URL format');
      }

      final mimeType = base64DataUrl.substring(5, commaIndex).split(';')[0];
      final base64String = base64DataUrl.substring(commaIndex + 1);
      final bytes = base64Decode(base64String);

      // Generate file extension from mime type
      String extension = 'jpg';
      if (mimeType.contains('png')) {
        extension = 'png';
      } else if (mimeType.contains('webp')) {
        extension = 'webp';
      } else if (mimeType.contains('gif')) {
        extension = 'gif';
      }

      final fileName = 'image.$extension';

      return await uploadImage(
        fileName: fileName,
        fileBytes: bytes,
        mimeType: mimeType,
        compress: compress,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        quality: quality,
      );
    } catch (e) {
      throw Exception('Failed to upload base64 image: $e');
    }
  }

  /// Upload a local file to ImageKit.io
  /// Returns the URL of the uploaded image
  static Future<String> uploadLocalFile(
    String filePath, {
    bool compress = true,
    int maxWidth = 1920,
    int maxHeight = 1920,
    int quality = 85,
  }) async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();

      // Get file extension
      final extension = filePath.split('.').last.toLowerCase();
      String mimeType = 'image/jpeg';
      if (extension == 'png') {
        mimeType = 'image/png';
      } else if (extension == 'webp') {
        mimeType = 'image/webp';
      } else if (extension == 'gif') {
        mimeType = 'image/gif';
      }

      final fileName = 'image.$extension';

      return await uploadImage(
        fileName: fileName,
        fileBytes: bytes,
        mimeType: mimeType,
        compress: compress,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        quality: quality,
      );
    } catch (e) {
      throw Exception('Failed to upload local file: $e');
    }
  }

  /// Delete an image from ImageKit.io
  /// Note: This operation requires authentication and should typically be done server-side
  static Future<bool> deleteImage(String fileId) async {
    if (!ImageKitConfig.isConfigured) {
      throw Exception('ImageKit is not configured');
    }

    if (!ImageKitConfig.hasPrivateKey) {
      throw Exception(
          'Private key is required for deletion. Consider using a backend proxy.');
    }

    try {
      final uri = Uri.parse('${ImageKitConfig.url}/files/$fileId');

      // Use basic authentication with private key
      final credentials =
          base64Encode(utf8.encode('${ImageKitConfig.privateKey}:'));

      final response = await http.delete(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $credentials',
        },
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      throw Exception('Failed to delete image from ImageKit: $e');
    }
  }

  /// Get a transformed image URL with ImageKit transformations
  static String getTransformedUrl(
    String imageUrl, {
    int? width,
    int? height,
    int? quality,
    String? format,
  }) {
    if (!ImageKitConfig.isConfigured || !isImageKitUrl(imageUrl)) {
      return imageUrl;
    }

    final transformations = <String>[];

    if (width != null) transformations.add('w-$width');
    if (height != null) transformations.add('h-$height');
    if (quality != null) transformations.add('q-$quality');
    if (format != null) transformations.add('f-$format');

    if (transformations.isEmpty) {
      return imageUrl;
    }

    final transformationString = transformations.join(',');

    // Add transformation to URL
    // ImageKit URL format: https://ik.imagekit.io/yourid/path?tr=transformations
    if (imageUrl.contains('?')) {
      // URL already has query parameters
      if (imageUrl.contains('tr=')) {
        // URL already has transformations
        return imageUrl.replaceFirst(
          'tr=',
          'tr=$transformationString,',
        );
      } else {
        // Add tr parameter
        return '$imageUrl&tr=$transformationString';
      }
    } else {
      // Add query parameter
      return '$imageUrl?tr=$transformationString';
    }
  }

  /// Check if a string is an ImageKit URL
  static bool isImageKitUrl(String url) {
    return url.contains('ik.imagekit.io') || url.contains(ImageKitConfig.url);
  }

  /// Migrate existing images (base64 or local paths) to ImageKit
  /// Returns a list of ImageKit URLs corresponding to the input paths
  static Future<List<String>> migrateImagesToImageKit(
    List<String> imagePaths, {
    bool compress = true,
    int maxWidth = 1920,
    int maxHeight = 1920,
    int quality = 85,
  }) async {
    final migratedUrls = <String>[];

    for (final path in imagePaths) {
      if (isImageKitUrl(path)) {
        // Already an ImageKit URL, keep as is
        migratedUrls.add(path);
      } else if (path.startsWith('data:')) {
        // Base64 data URL, upload to ImageKit
        try {
          final imageUrl = await uploadBase64Image(
            path,
            compress: compress,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
            quality: quality,
          );
          migratedUrls.add(imageUrl);
        } catch (e) {
          // Keep original if upload fails
          migratedUrls.add(path);
        }
      } else if (!kIsWeb) {
        // Local file path, upload to ImageKit
        try {
          final imageUrl = await uploadLocalFile(
            path,
            compress: compress,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
            quality: quality,
          );
          migratedUrls.add(imageUrl);
        } catch (e) {
          // Keep original if upload fails
          migratedUrls.add(path);
        }
      } else {
        // Keep as is for other cases
        migratedUrls.add(path);
      }
    }

    return migratedUrls;
  }

  /// List files from ImageKit.io
  /// Requires private key and should typically be done server-side
  static Future<Map<String, dynamic>> listFiles({
    int? skip,
    int? limit,
    String? folder,
  }) async {
    if (!ImageKitConfig.isConfigured) {
      throw Exception('ImageKit is not configured');
    }

    if (!ImageKitConfig.hasPrivateKey) {
      throw Exception(
          'Private key is required for listing files. Consider using a backend proxy.');
    }

    try {
      final uri = Uri.parse('${ImageKitConfig.url}/files');

      // Use basic authentication with private key
      final credentials =
          base64Encode(utf8.encode('${ImageKitConfig.privateKey}:'));

      final queryParams = <String, String>{};
      if (skip != null) queryParams['skip'] = skip.toString();
      if (limit != null) queryParams['limit'] = limit.toString();
      if (folder != null) queryParams['folder'] = folder;

      final requestUri = uri.replace(queryParameters: queryParams);

      final response = await http.get(
        requestUri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $credentials',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
            'Failed to list files: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to list files from ImageKit: $e');
    }
  }

  /// Get file details from ImageKit.io
  /// Requires private key and should typically be done server-side
  static Future<Map<String, dynamic>> getFileDetails(String fileId) async {
    if (!ImageKitConfig.isConfigured) {
      throw Exception('ImageKit is not configured');
    }

    if (!ImageKitConfig.hasPrivateKey) {
      throw Exception(
          'Private key is required for getting file details. Consider using a backend proxy.');
    }

    try {
      final uri = Uri.parse('${ImageKitConfig.url}/files/$fileId/details');

      // Use basic authentication with private key
      final credentials =
          base64Encode(utf8.encode('${ImageKitConfig.privateKey}:'));

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $credentials',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
            'Failed to get file details: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Failed to get file details from ImageKit: $e');
    }
  }

  /// Update file metadata in ImageKit.io
  /// Requires private key and should typically be done server-side
  static Future<bool> updateFileMetadata(
      String fileId, Map<String, dynamic> metadata) async {
    if (!ImageKitConfig.isConfigured) {
      throw Exception('ImageKit is not configured');
    }

    if (!ImageKitConfig.hasPrivateKey) {
      throw Exception(
          'Private key is required for updating metadata. Consider using a backend proxy.');
    }

    try {
      final uri = Uri.parse('${ImageKitConfig.url}/files/$fileId/metadata');

      // Use basic authentication with private key
      final credentials =
          base64Encode(utf8.encode('${ImageKitConfig.privateKey}:'));

      final response = await http.patch(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Basic $credentials',
        },
        body: jsonEncode(metadata),
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      throw Exception('Failed to update file metadata: $e');
    }
  }
}
