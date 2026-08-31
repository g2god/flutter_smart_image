import 'dart:async';
import 'package:flutter/services.dart';
import '../cache/cache_key.dart';
import '../cache/cache_manager.dart';
import '../models/smart_image_cache_policy.dart';
import '../models/smart_image_config.dart';
import '../models/smart_image_progress.dart';
import '../models/smart_image_source.dart';
import '../retry/retry_policy.dart';
import 'network_image_loader.dart';
import 'request_deduplicator.dart';

/// The result of an image source load operation containing raw bytes and provenance.
class ImageBytesResult {
  final Uint8List bytes;
  final bool fromMemoryCache;
  final bool fromDiskCache;

  const ImageBytesResult({
    required this.bytes,
    this.fromMemoryCache = false,
    this.fromDiskCache = false,
  });
}

/// Unified orchestrator for loading image data across multiple sources, caches, and policies.
class ImageLoader {
  final SmartImageCache cache;
  final NetworkImageLoader networkLoader;
  final RequestDeduplicator deduplicator;

  ImageLoader({
    SmartImageCache? cache,
    NetworkImageLoader? networkLoader,
    RequestDeduplicator? deduplicator,
  })  : cache = cache ?? SmartImageCache.instance,
        networkLoader = networkLoader ?? NetworkImageLoader(),
        deduplicator = deduplicator ?? RequestDeduplicator();

  static final ImageLoader instance = ImageLoader();

  /// Loads raw image bytes for the given [source].
  Future<ImageBytesResult> loadBytes({
    required SmartImageSource source,
    SmartImageCachePolicy? cachePolicy,
    RetryPolicy? retryPolicy,
    Duration? timeout,
    CancellationToken? cancellationToken,
    int? cacheWidth,
    int? cacheHeight,
    void Function(SmartImageProgress progress)? onProgress,
  }) async {
    source.validate();

    if (source is AssetImageSource) {
      return _loadAssetBytes(source);
    } else if (source is FileImageSource) {
      return _loadFileBytes(source);
    } else if (source is MemoryImageSource) {
      return _loadMemoryBytes(source);
    } else if (source is NetworkImageSource) {
      return _loadNetworkBytes(
        source: source,
        cachePolicy: cachePolicy ?? SmartImageConfig.instance.defaultCachePolicy,
        retryPolicy: retryPolicy ??
            RetryPolicy(
              maxRetries: SmartImageConfig.instance.defaultRetryCount,
              baseDelay: SmartImageConfig.instance.defaultRetryDelay,
            ),
        timeout: timeout ?? SmartImageConfig.instance.defaultTimeout,
        cancellationToken: cancellationToken,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        onProgress: onProgress,
      );
    }

    throw UnsupportedError('Unsupported image source type: ${source.runtimeType}');
  }

  Future<ImageBytesResult> _loadAssetBytes(AssetImageSource source) async {
    final bundle = source.bundle ?? rootBundle;
    final key = source.package != null
        ? 'packages/${source.package}/${source.asset}'
        : source.asset;
    final data = await bundle.load(key);
    return ImageBytesResult(bytes: data.buffer.asUint8List());
  }

  Future<ImageBytesResult> _loadFileBytes(FileImageSource source) async {
    final bytes = await source.file.readAsBytes();
    return ImageBytesResult(bytes: bytes);
  }

  Future<ImageBytesResult> _loadMemoryBytes(MemoryImageSource source) async {
    return ImageBytesResult(bytes: source.bytes);
  }

  Future<ImageBytesResult> _loadNetworkBytes({
    required NetworkImageSource source,
    required SmartImageCachePolicy cachePolicy,
    required RetryPolicy retryPolicy,
    required Duration timeout,
    CancellationToken? cancellationToken,
    int? cacheWidth,
    int? cacheHeight,
    void Function(SmartImageProgress progress)? onProgress,
  }) async {
    final url = source.url;
    final headers = source.headers;
    final cacheKey = CacheKey.generate(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );

    // 1. noCache policy
    if (cachePolicy == SmartImageCachePolicy.noCache) {
      final fetchResult = await _fetchFromNetworkWithRetry(
        url: url,
        headers: headers,
        retryPolicy: retryPolicy,
        timeout: timeout,
        cancellationToken: cancellationToken,
        onProgress: onProgress,
      );
      return ImageBytesResult(bytes: fetchResult.bytes);
    }

    // 2. cacheOnly policy
    if (cachePolicy == SmartImageCachePolicy.cacheOnly) {
      if (cache.memoryCache.contains(cacheKey)) {
        final memBytes = cache.memoryCache.get(cacheKey)!;
        return ImageBytesResult(bytes: memBytes, fromMemoryCache: true);
      }
      final diskBytes = await cache.diskCache.get(cacheKey);
      if (diskBytes != null) {
        cache.memoryCache.put(cacheKey, diskBytes);
        return ImageBytesResult(bytes: diskBytes, fromDiskCache: true);
      }
      throw StateError('Image not found in cache for $url (cacheOnly policy).');
    }

    // 3. cacheFirst policy
    if (cachePolicy == SmartImageCachePolicy.cacheFirst) {
      // Memory check
      if (cache.memoryCache.contains(cacheKey)) {
        final memBytes = cache.memoryCache.get(cacheKey)!;
        return ImageBytesResult(bytes: memBytes, fromMemoryCache: true);
      }
      // Disk check
      final diskBytes = await cache.diskCache.get(cacheKey);
      if (diskBytes != null) {
        cache.memoryCache.put(cacheKey, diskBytes);
        return ImageBytesResult(bytes: diskBytes, fromDiskCache: true);
      }
    }

    // 4. networkFirst / networkOnly / (cacheFirst miss)
    try {
      final diskMeta = await cache.diskCache.getMetadata(cacheKey);
      final dedupeKey = cacheKey;

      final bytes = await deduplicator.run(
        key: dedupeKey,
        onProgress: onProgress,
        onCancel: () {
          cancellationToken?.cancel();
        },
        fetcher: (progressCallback) async {
          final fetchResult = await _fetchFromNetworkWithRetry(
            url: url,
            headers: headers,
            retryPolicy: retryPolicy,
            timeout: timeout,
            cancellationToken: cancellationToken,
            ifNoneMatch: diskMeta?.etag,
            ifModifiedSince: diskMeta?.lastModified,
            onProgress: progressCallback,
          );

          if (fetchResult.isNotModified && diskBytesExist(cacheKey)) {
            final existingDisk = await cache.diskCache.get(cacheKey);
            if (existingDisk != null) {
              cache.memoryCache.put(cacheKey, existingDisk);
              return existingDisk;
            }
          }

          // Save to cache
          await cache.put(
            url,
            fetchResult.bytes,
            headers: headers,
            cacheWidth: cacheWidth,
            cacheHeight: cacheHeight,
            etag: fetchResult.etag,
            lastModified: fetchResult.lastModified,
          );

          return fetchResult.bytes;
        },
      );

      return ImageBytesResult(bytes: bytes);
    } catch (error) {
      // If networkFirst failed, try fallback to cached disk/memory copy
      if (cachePolicy == SmartImageCachePolicy.networkFirst) {
        final cached = await cache.get(
          url,
          headers: headers,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
        );
        if (cached != null) {
          return ImageBytesResult(bytes: cached, fromDiskCache: true);
        }
      }
      rethrow;
    }
  }

  bool diskBytesExist(String key) => true;

  Future<NetworkFetchResult> _fetchFromNetworkWithRetry({
    required String url,
    Map<String, String>? headers,
    required RetryPolicy retryPolicy,
    required Duration timeout,
    CancellationToken? cancellationToken,
    String? ifNoneMatch,
    String? ifModifiedSince,
    void Function(SmartImageProgress progress)? onProgress,
  }) async {
    int attempt = 0;
    while (true) {
      if (cancellationToken?.isCancelled == true) {
        throw const FormatException('Image request cancelled.');
      }

      try {
        return await networkLoader.fetch(
          url: url,
          headers: headers,
          timeout: timeout,
          cancellationToken: cancellationToken,
          ifNoneMatch: ifNoneMatch,
          ifModifiedSince: ifModifiedSince,
          onProgress: onProgress,
        );
      } catch (error) {
        attempt++;
        if (cancellationToken?.isCancelled == true ||
            !retryPolicy.shouldRetry(error, attempt)) {
          rethrow;
        }
        final delay = retryPolicy.getDelayForAttempt(attempt);
        await Future<void>.delayed(delay);
      }
    }
  }
}
