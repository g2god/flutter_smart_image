import 'smart_image_cache_policy.dart';
import 'smart_image_transition.dart';

/// Global and instance configuration for `flutter_smart_image`.
class SmartImageConfig {
  /// Maximum memory cache size in bytes. Default: 100 MB.
  final int maxMemoryCacheBytes;

  /// Maximum number of image entries in the memory cache. Default: 250.
  final int maxMemoryCacheCount;

  /// Maximum disk cache size in bytes. Default: 250 MB.
  final int maxDiskCacheBytes;

  /// Maximum age before a disk cache entry is considered expired. Default: 30 days.
  final Duration maxDiskCacheAge;

  /// Default timeout for network image requests. Default: 15 seconds.
  final Duration defaultTimeout;

  /// Default automatic retry attempts. Default: 2.
  final int defaultRetryCount;

  /// Default base delay for exponential backoff retries. Default: 500 milliseconds.
  final Duration defaultRetryDelay;

  /// Default cache lookup strategy. Default: [SmartImageCachePolicy.cacheFirst].
  final SmartImageCachePolicy defaultCachePolicy;

  /// Default transition style when an image finishes loading. Default: [SmartImageTransition.fade].
  final SmartImageTransition defaultTransition;

  /// Default transition duration. Default: 250ms.
  final Duration defaultTransitionDuration;

  /// Whether to persist authenticated network images to disk cache.
  /// Set to false (recommended) to prevent storing private user media across sessions/users.
  final bool cacheAuthenticatedImagesToDisk;

  const SmartImageConfig({
    this.maxMemoryCacheBytes = 100 * 1024 * 1024, // 100 MB
    this.maxMemoryCacheCount = 250,
    this.maxDiskCacheBytes = 250 * 1024 * 1024, // 250 MB
    this.maxDiskCacheAge = const Duration(days: 30),
    this.defaultTimeout = const Duration(seconds: 15),
    this.defaultRetryCount = 2,
    this.defaultRetryDelay = const Duration(milliseconds: 500),
    this.defaultCachePolicy = SmartImageCachePolicy.cacheFirst,
    this.defaultTransition = SmartImageTransition.fade,
    this.defaultTransitionDuration = const Duration(milliseconds: 250),
    this.cacheAuthenticatedImagesToDisk = false,
  });

  /// The active global configuration instance.
  static SmartImageConfig _instance = const SmartImageConfig();

  /// Gets the current global configuration.
  static SmartImageConfig get instance => _instance;

  /// Sets the global configuration for the entire application.
  static void setInstance(SmartImageConfig config) {
    _instance = config;
  }

  /// Copies this config with optional overridden values.
  SmartImageConfig copyWith({
    int? maxMemoryCacheBytes,
    int? maxMemoryCacheCount,
    int? maxDiskCacheBytes,
    Duration? maxDiskCacheAge,
    Duration? defaultTimeout,
    int? defaultRetryCount,
    Duration? defaultRetryDelay,
    SmartImageCachePolicy? defaultCachePolicy,
    SmartImageTransition? defaultTransition,
    Duration? defaultTransitionDuration,
    bool? cacheAuthenticatedImagesToDisk,
  }) {
    return SmartImageConfig(
      maxMemoryCacheBytes: maxMemoryCacheBytes ?? this.maxMemoryCacheBytes,
      maxMemoryCacheCount: maxMemoryCacheCount ?? this.maxMemoryCacheCount,
      maxDiskCacheBytes: maxDiskCacheBytes ?? this.maxDiskCacheBytes,
      maxDiskCacheAge: maxDiskCacheAge ?? this.maxDiskCacheAge,
      defaultTimeout: defaultTimeout ?? this.defaultTimeout,
      defaultRetryCount: defaultRetryCount ?? this.defaultRetryCount,
      defaultRetryDelay: defaultRetryDelay ?? this.defaultRetryDelay,
      defaultCachePolicy: defaultCachePolicy ?? this.defaultCachePolicy,
      defaultTransition: defaultTransition ?? this.defaultTransition,
      defaultTransitionDuration:
          defaultTransitionDuration ?? this.defaultTransitionDuration,
      cacheAuthenticatedImagesToDisk:
          cacheAuthenticatedImagesToDisk ?? this.cacheAuthenticatedImagesToDisk,
    );
  }
}
