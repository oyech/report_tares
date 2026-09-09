import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:report_tares/services/imagekit_service.dart';

void main() {
  final logger = Logger('ImageKitUploadTest');
  
  group('ImageKit Upload Test', () {
    test('Upload simple test image', () async {
      // Create a simple test image (1x1 red pixel PNG)
      final testImageData = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR chunk
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1x1 image
        0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
        0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41, // IDAT chunk
        0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
        0x00, 0x03, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, // IEND chunk
        0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82
      ]);

      try {
        final imageUrl = await ImageKitService.uploadImage(
          fileName: 'test_image.png',
          fileBytes: testImageData,
          mimeType: 'image/png',
        );

        logger.info('Upload successful! Image URL: $imageUrl');
        
        // Verify the URL is valid
        expect(imageUrl, isNotEmpty);
        expect(imageUrl, contains('https://'));
        expect(imageUrl, contains('ik.imagekit.io'));
        
      } catch (e) {
        logger.severe('Upload failed: $e');
        rethrow;
      }
    }, timeout: const Timeout(Duration(seconds: 30)));
  });
}
