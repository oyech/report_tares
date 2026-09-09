import 'package:flutter_test/flutter_test.dart';
import 'package:report_tares/services/imagekit_service.dart';

void main() {
  group('ImageKitService', () {
    test('isImageKitUrl should identify ImageKit URLs', () {
      expect(
          ImageKitService.isImageKitUrl(
              'https://ik.imagekit.io/eo32fcphw/test.jpg'),
          true);
      expect(
          ImageKitService.isImageKitUrl(
              'https://ik.imagekit.io/abc123/image.png'),
          true);
      expect(ImageKitService.isImageKitUrl('https://example.com/image.jpg'),
          false);
      expect(
          ImageKitService.isImageKitUrl('data:image/jpeg;base64,test'), false);
    });

    test('getTransformedUrl should add transformations to ImageKit URLs', () {
      final imageUrl = 'https://ik.imagekit.io/eo32fcphw/test.jpg';
      final transformed = ImageKitService.getTransformedUrl(
        imageUrl,
        width: 200,
        height: 200,
        quality: 80,
      );

      expect(transformed, contains('tr='));
      expect(transformed, contains('w-200'));
      expect(transformed, contains('h-200'));
      expect(transformed, contains('q-80'));
    });

    test('getTransformedUrl should return original URL for non-ImageKit URLs',
        () {
      final imageUrl = 'https://example.com/image.jpg';
      final transformed = ImageKitService.getTransformedUrl(
        imageUrl,
        width: 200,
        height: 200,
      );

      expect(transformed, equals(imageUrl));
    });

    test('migrateImagesToImageKit should handle empty list', () async {
      final result = await ImageKitService.migrateImagesToImageKit([]);
      expect(result, isEmpty);
    });

    test('migrateImagesToImageKit should keep ImageKit URLs unchanged',
        () async {
      final imageKitUrl = 'https://ik.imagekit.io/eo32fcphw/test.jpg';
      final result =
          await ImageKitService.migrateImagesToImageKit([imageKitUrl]);

      expect(result, hasLength(1));
      expect(result.first, equals(imageKitUrl));
    });
  });
}
