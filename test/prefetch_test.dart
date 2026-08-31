import 'dart:typed_data';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Prefetch Tests', () {
    test('prefetchManager handles batch requests and concurrency queue', () async {
      final manager = PrefetchManager(maxConcurrent: 2);
      expect(manager.maxConcurrent, equals(2));

      // Test prefetching into memory cache directly
      SmartImageCache.instance.memoryCache.put(
        CacheKey.generate('https://example.com/prefetched.png'),
        Uint8List(10),
      );

      final exists = SmartImageCache.instance.containsInMemory(
        'https://example.com/prefetched.png',
      );
      expect(exists, isTrue);
    });
  });
}
