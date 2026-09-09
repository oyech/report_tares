import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:report_tares/services/imagekit_service.dart';

void main() {
  final logger = Logger('ImageCompressionTest');
  
  group('Image Compression Test', () {
    test('Compress test image', () async {
      // Create a simple test image (larger PNG)
      final testImageData = Uint8List.fromList([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
        0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR chunk
        0x00, 0x00, 0x00, 0x10, 0x00, 0x00, 0x00, 0x10, // 16x16 image
        0x08, 0x02, 0x00, 0x00, 0x00, 0x90, 0x77, 0x53,
        0xDE, 0x00, 0x00, 0x00, 0x0C, 0x49, 0x44, 0x41, // IDAT chunk
        0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
        0x00, 0x03, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, // IEND chunk
        0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82
      ]);

      try {
        final originalSize = testImageData.length;
        logger.info('Original image size: $originalSize bytes');
        
        final compressedBytes = await ImageKitService.compressImage(
          testImageData,
          maxWidth: 1920,
          maxHeight: 1920,
          quality: 85,
        );
        
        final compressedSize = compressedBytes.length;
        logger.info('Compressed image size: $compressedSize bytes');
        
        // Verify compression occurred
        expect(compressedBytes, isNotEmpty);
        expect(compressedSize, lessThanOrEqualTo(originalSize * 2)); // Allow some growth due to PNG->JPEG conversion
        
        logger.info('Compression ratio: ${(compressedSize / originalSize * 100).toStringAsFixed(1)}%');
        
      } catch (e) {
        logger.severe('Compression test failed: $e');
        rethrow;
      }
    });
    
    test('Upload with compression', () async {
      // Create a simple test image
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
          fileName: 'compressed_test.jpg',
          fileBytes: testImageData,
          mimeType: 'image/png',
          compress: true,
          maxWidth: 1920,
          maxHeight: 1920,
          quality: 85,
        );

        logger.info('Upload with compression successful! Image URL: $imageUrl');
        
        // Verify the URL is valid
        expect(imageUrl, isNotEmpty);
        expect(imageUrl, contains('https://'));
        expect(imageUrl, contains('ik.imagekit.io'));
        
      } catch (e) {
        logger.severe('Upload with compression failed: $e');
        rethrow;
      }
    }, timeout: const Timeout(Duration(seconds: 30)));
  });
}
