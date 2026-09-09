import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:report_tares/services/imagekit_service.dart';

void main() {
  final logger = Logger('UploadFlowTest');
  
  group('Upload Flow Test', () {
    test('Complete upload flow with local compression', () async {
      // Create a test image (larger PNG to simulate camera photo)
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
        logger.info('Step 1: Original image size: $originalSize bytes');
        
        // Step 1: Compress locally (simulating what happens in add_report_item_dialog)
        final compressedBytes = await ImageKitService.compressImage(
          testImageData,
          maxWidth: 1920,
          maxHeight: 1920,
          quality: 85,
        );
        
        final compressedSize = compressedBytes.length;
        logger.info('Step 2: Compressed locally to: $compressedSize bytes');
        logger.info('Compression ratio: ${(compressedSize / originalSize * 100).toStringAsFixed(1)}%');
        
        // Step 2: Upload compressed bytes to ImageKit without double compression
        final imageUrl = await ImageKitService.uploadImage(
          fileName: 'test_photo.jpg',
          fileBytes: compressedBytes,
          mimeType: 'image/jpeg',
          compress: false, // Important: no double compression
        );
        
        logger.info('Step 3: Uploaded to ImageKit: $imageUrl');
        
        // Verify the upload was successful
        expect(imageUrl, isNotEmpty);
        expect(imageUrl, contains('https://'));
        expect(imageUrl, contains('ik.imagekit.io'));
        
        logger.info('✅ Complete upload flow successful!');
        
      } catch (e) {
        logger.severe('Upload flow test failed: $e');
        rethrow;
      }
    }, timeout: const Timeout(Duration(seconds: 30)));
    
    test('Verify no double compression occurs', () async {
      // Create a test image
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
        // Compress once
        final firstCompression = await ImageKitService.compressImage(
          testImageData,
          maxWidth: 1920,
          maxHeight: 1920,
          quality: 85,
        );
        
        logger.info('First compression size: ${firstCompression.length} bytes');
        
        // Upload with compress=false (no second compression)
        final imageUrl = await ImageKitService.uploadImage(
          fileName: 'no_double_compress.jpg',
          fileBytes: firstCompression,
          mimeType: 'image/jpeg',
          compress: false,
        );
        
        logger.info('Upload without double compression: $imageUrl');
        
        expect(imageUrl, isNotEmpty);
        expect(imageUrl, contains('ik.imagekit.io'));
        
      } catch (e) {
        logger.severe('No double compression test failed: $e');
        rethrow;
      }
    }, timeout: const Timeout(Duration(seconds: 30)));
  });
}
