import 'dart:math' as math;

/// Policy dictating retry attempts, exponential backoff delays, and error retryability.
class RetryPolicy {
  /// Maximum number of retry attempts after the initial failure.
  final int maxRetries;

  /// Base delay duration before the first retry attempt.
  final Duration baseDelay;

  /// Maximum upper bound on retry delay.
  final Duration maxDelay;

  /// Multiplier for exponential backoff calculation.
  final double backoffMultiplier;

  /// Optional predicate to determine if a specific error is retryable.
  final bool Function(Object error)? isRetryable;

  const RetryPolicy({
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 10),
    this.backoffMultiplier = 2.0,
    this.isRetryable,
  });

  /// Calculates the backoff delay duration for an 1-based [attempt] index.
  Duration getDelayForAttempt(int attempt) {
    if (attempt <= 0) return Duration.zero;
    final delayMs = baseDelay.inMilliseconds *
        math.pow(backoffMultiplier, attempt - 1);
    final cappedMs = math.min(delayMs, maxDelay.inMilliseconds.toDouble());
    return Duration(milliseconds: cappedMs.round());
  }

  /// Determines whether the given error should trigger a retry attempt.
  bool shouldRetry(Object error, int currentAttempt) {
    if (currentAttempt > maxRetries) return false;
    if (isRetryable != null) {
      return isRetryable!(error);
    }
    return defaultIsRetryable(error);
  }

  /// Default retryable error filter: avoids retrying permanent HTTP client errors (400, 401, 403, 404).
  static bool defaultIsRetryable(Object error) {
    final str = error.toString().toLowerCase();
    if (str.contains('404') ||
        str.contains('not found') ||
        str.contains('401') ||
        str.contains('unauthorized') ||
        str.contains('403') ||
        str.contains('forbidden')) {
      return false;
    }
    return true;
  }
}
