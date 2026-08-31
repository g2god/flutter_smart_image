import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RetryPolicy Tests', () {
    test('calculates exponential backoff delay correctly', () {
      const policy = RetryPolicy(
        maxRetries: 3,
        baseDelay: Duration(milliseconds: 500),
        backoffMultiplier: 2.0,
        maxDelay: Duration(seconds: 5),
      );

      expect(policy.getDelayForAttempt(1), equals(const Duration(milliseconds: 500)));
      expect(policy.getDelayForAttempt(2), equals(const Duration(milliseconds: 1000)));
      expect(policy.getDelayForAttempt(3), equals(const Duration(milliseconds: 2000)));
      expect(policy.getDelayForAttempt(4), equals(const Duration(milliseconds: 4000)));
      expect(policy.getDelayForAttempt(5), equals(const Duration(milliseconds: 5000))); // capped by maxDelay
    });

    test('respects maxRetries threshold', () {
      const policy = RetryPolicy(maxRetries: 2);
      expect(policy.shouldRetry(Exception('Network error'), 1), isTrue);
      expect(policy.shouldRetry(Exception('Network error'), 2), isTrue);
      expect(policy.shouldRetry(Exception('Network error'), 3), isFalse);
    });

    test('filters non-retryable 4xx client errors by default', () {
      const policy = RetryPolicy(maxRetries: 3);

      expect(policy.shouldRetry('HTTP 404: Not Found', 1), isFalse);
      expect(policy.shouldRetry('HTTP 401: Unauthorized', 1), isFalse);
      expect(policy.shouldRetry('HTTP 403: Forbidden', 1), isFalse);

      expect(policy.shouldRetry('HTTP 500: Internal Server Error', 1), isTrue);
      expect(policy.shouldRetry('SocketException: Connection refused', 1), isTrue);
      expect(policy.shouldRetry('TimeoutException', 1), isTrue);
    });
  });
}
