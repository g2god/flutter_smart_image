import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DiskCache Tests', () {
    late Directory tempDir;
    late DiskCache diskCache;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('disk_cache_test_');
      diskCache = DiskCache(
        directory: tempDir,
        maxBytes: 1024 * 1024,
        maxAge: const Duration(days: 1),
      );
    });

    tearDown(() async {
      try {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      } catch (_) {}
    });

    test('stores and retrieves bytes atomically', () async {
      final bytes = Uint8List.fromList([10, 20, 30, 40]);
      await diskCache.put('test_key', bytes);

      final exists = await diskCache.contains('test_key');
      expect(exists, isTrue);

      final loaded = await diskCache.get('test_key');
      expect(loaded, equals(bytes));
    });

    test('removes entries cleanly', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      await diskCache.put('k1', bytes);
      expect(await diskCache.contains('k1'), isTrue);

      await diskCache.remove('k1');
      expect(await diskCache.contains('k1'), isFalse);
      expect(await diskCache.get('k1'), isNull);
    });

    test('calculates disk cache size', () async {
      final bytes1 = Uint8List(100);
      final bytes2 = Uint8List(200);

      await diskCache.put('k1', bytes1);
      await diskCache.put('k2', bytes2);

      final size = await diskCache.getSizeInBytes();
      expect(size, greaterThanOrEqualTo(300));
    });

    test('clear() removes all cache files', () async {
      await diskCache.put('k1', Uint8List(50));
      await diskCache.put('k2', Uint8List(50));

      await diskCache.clear();
      expect(await diskCache.contains('k1'), isFalse);
      expect(await diskCache.contains('k2'), isFalse);
    });

    test('stores and retrieves etag metadata', () async {
      final bytes = Uint8List.fromList([1, 2, 3]);
      await diskCache.put('etag_key', bytes, etag: '"abc123etag"', lastModified: 'Wed, 21 Oct 2025 07:28:00 GMT');

      final meta = await diskCache.getMetadata('etag_key');
      expect(meta, isNotNull);
      expect(meta!.etag, equals('"abc123etag"'));
      expect(meta.lastModified, equals('Wed, 21 Oct 2025 07:28:00 GMT'));
    });
  });
}
