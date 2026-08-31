import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SmartImageSource Tests', () {
    test('NetworkImageSource validation', () {
      const valid = NetworkImageSource(url: 'https://example.com/a.png');
      expect(() => valid.validate(), returnsNormally);
      expect(valid.identity, equals('https://example.com/a.png'));

      const invalid = NetworkImageSource(url: '   ');
      expect(() => invalid.validate(), throwsArgumentError);
    });

    test('AssetImageSource validation', () {
      const valid = AssetImageSource(asset: 'assets/icon.png', package: 'my_pkg');
      expect(() => valid.validate(), returnsNormally);
      expect(valid.identity, equals('my_pkg/assets/icon.png'));

      const invalid = AssetImageSource(asset: '');
      expect(() => invalid.validate(), throwsArgumentError);
    });

    test('FileImageSource validation', () {
      final valid = FileImageSource(file: File('image.png'));
      expect(() => valid.validate(), returnsNormally);
      expect(valid.identity, equals('image.png'));

      final invalid = FileImageSource(file: File(''));
      expect(() => invalid.validate(), throwsArgumentError);
    });

    test('MemoryImageSource validation', () {
      final valid = MemoryImageSource(bytes: Uint8List.fromList([1, 2, 3]));
      expect(() => valid.validate(), returnsNormally);

      final invalid = MemoryImageSource(bytes: Uint8List(0));
      expect(() => invalid.validate(), throwsArgumentError);
    });

    test('asserts against conflicting sources in SmartImage constructor', () {
      expect(
        () => SmartImage(url: 'https://example.com/1.png', asset: 'assets/2.png'),
        throwsAssertionError,
      );
    });
  });
}
