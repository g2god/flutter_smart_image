import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CacheKey Tests', () {
    test('generates deterministic SHA-256 keys', () {
      final key1 = CacheKey.generate('https://example.com/image.png');
      final key2 = CacheKey.generate('https://example.com/image.png');
      expect(key1, equals(key2));
      expect(key1.length, equals(64)); // SHA-256 hex length
    });

    test('generates different keys for different URLs', () {
      final key1 = CacheKey.generate('https://example.com/image1.png');
      final key2 = CacheKey.generate('https://example.com/image2.png');
      expect(key1, isNot(equals(key2)));
    });

    test('incorporates dimensions into cache key', () {
      final key1 = CacheKey.generate('https://example.com/image.png', cacheWidth: 200);
      final key2 = CacheKey.generate('https://example.com/image.png', cacheWidth: 400);
      final keyDefault = CacheKey.generate('https://example.com/image.png');

      expect(key1, isNot(equals(key2)));
      expect(key1, isNot(equals(keyDefault)));
    });

    test('incorporates auth headers to isolate user cache keys', () {
      final keyUnauth = CacheKey.generate('https://example.com/private.png');
      final keyUserA = CacheKey.generate(
        'https://example.com/private.png',
        headers: {'Authorization': 'Bearer token_user_A'},
      );
      final keyUserB = CacheKey.generate(
        'https://example.com/private.png',
        headers: {'Authorization': 'Bearer token_user_B'},
      );

      expect(keyUserA, isNot(equals(keyUnauth)));
      expect(keyUserA, isNot(equals(keyUserB)));
    });

    test('hasAuthHeaders correctly identifies sensitive headers', () {
      expect(CacheKey.hasAuthHeaders(null), isFalse);
      expect(CacheKey.hasAuthHeaders({'Accept': 'image/webp'}), isFalse);
      expect(CacheKey.hasAuthHeaders({'Authorization': 'Bearer xyz'}), isTrue);
      expect(CacheKey.hasAuthHeaders({'Cookie': 'session=123'}), isTrue);
      expect(CacheKey.hasAuthHeaders({'x-auth-token': 'abc'}), isTrue);
    });
  });
}
