import 'dart:typed_data';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RequestDeduplicator Tests', () {
    test('merges multiple concurrent requests for same key into one fetch', () async {
      final deduplicator = RequestDeduplicator();
      int fetchCallCount = 0;

      Future<Uint8List> mockFetch(void Function(SmartImageProgress) onProgress) async {
        fetchCallCount++;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return Uint8List.fromList([1, 2, 3]);
      }

      // Launch 5 simultaneous requests for the same key
      final futures = List.generate(
        5,
        (i) => deduplicator.run(
          key: 'shared_key',
          fetcher: mockFetch,
          onCancel: () {},
        ),
      );

      expect(deduplicator.activeRequestCount, equals(1));

      final results = await Future.wait(futures);

      expect(fetchCallCount, equals(1)); // Only 1 actual fetch execution
      for (final res in results) {
        expect(res, equals(Uint8List.fromList([1, 2, 3])));
      }
      expect(deduplicator.activeRequestCount, equals(0));
    });

    test('separate keys trigger distinct fetches', () async {
      final deduplicator = RequestDeduplicator();
      int fetchCount = 0;

      Future<Uint8List> mockFetch(void Function(SmartImageProgress) onProgress) async {
        fetchCount++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return Uint8List.fromList([fetchCount]);
      }

      final f1 = deduplicator.run(key: 'keyA', fetcher: mockFetch, onCancel: () {});
      final f2 = deduplicator.run(key: 'keyB', fetcher: mockFetch, onCancel: () {});

      expect(deduplicator.activeRequestCount, equals(2));
      await Future.wait([f1, f2]);
      expect(fetchCount, equals(2));
      expect(deduplicator.activeRequestCount, equals(0));
    });
  });
}
