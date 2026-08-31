import 'dart:typed_data';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MemoryCache Tests', () {
    test('stores and retrieves bytes correctly', () {
      final cache = MemoryCache(maxBytes: 1024, maxCount: 10);
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);

      cache.put('key1', bytes);
      expect(cache.contains('key1'), isTrue);
      expect(cache.get('key1'), equals(bytes));
      expect(cache.count, equals(1));
      expect(cache.currentSizeBytes, equals(5));
    });

    test('evicts oldest items when maxCount is reached', () {
      final cache = MemoryCache(maxBytes: 1024, maxCount: 2);
      final b1 = Uint8List.fromList([1]);
      final b2 = Uint8List.fromList([2]);
      final b3 = Uint8List.fromList([3]);

      cache.put('k1', b1);
      cache.put('k2', b2);
      expect(cache.count, equals(2));

      // Adding 3rd item should evict k1
      cache.put('k3', b3);
      expect(cache.count, equals(2));
      expect(cache.contains('k1'), isFalse);
      expect(cache.contains('k2'), isTrue);
      expect(cache.contains('k3'), isTrue);
    });

    test('evicts oldest items when maxBytes is reached', () {
      final cache = MemoryCache(maxBytes: 10, maxCount: 100);
      final b1 = Uint8List(6); // 6 bytes
      final b2 = Uint8List(6); // 6 bytes

      cache.put('k1', b1);
      expect(cache.currentSizeBytes, equals(6));

      // Adding b2 totals 12 bytes > 10, should evict k1
      cache.put('k2', b2);
      expect(cache.contains('k1'), isFalse);
      expect(cache.contains('k2'), isTrue);
      expect(cache.currentSizeBytes, equals(6));
    });

    test('LRU access order is preserved on get()', () {
      final cache = MemoryCache(maxBytes: 1000, maxCount: 2);
      final b1 = Uint8List(1);
      final b2 = Uint8List(1);
      final b3 = Uint8List(1);

      cache.put('k1', b1);
      cache.put('k2', b2);

      // Access k1 so it becomes more recently used than k2
      cache.get('k1');

      // Now insert k3 -> should evict k2 (oldest), not k1
      cache.put('k3', b3);
      expect(cache.contains('k2'), isFalse);
      expect(cache.contains('k1'), isTrue);
      expect(cache.contains('k3'), isTrue);
    });

    test('clear() resets cache completely', () {
      final cache = MemoryCache(maxBytes: 1000, maxCount: 10);
      cache.put('k1', Uint8List(10));
      cache.put('k2', Uint8List(20));

      expect(cache.count, equals(2));
      cache.clear();
      expect(cache.count, equals(0));
      expect(cache.currentSizeBytes, equals(0));
    });
  });
}
