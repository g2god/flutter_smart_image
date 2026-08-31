import 'dart:typed_data';
import '../models/smart_image_config.dart';
import 'cache_key.dart';
import 'disk_cache.dart';
import 'memory_cache.dart';

/// Unified cache manager coordinating both in-memory and persistent disk caches.
class SmartImageCache {
  final MemoryCache memoryCache;
  final DiskCache diskCache;

  SmartImageCache({
    MemoryCache? memoryCache,
    DiskCache? diskCache,
  })  : memoryCache = memoryCache ??
            MemoryCache(
              maxBytes: SmartImageConfig.instance.maxMemoryCacheBytes,
              maxCount: SmartImageConfig.instance.maxMemoryCacheCount,
            ),
        diskCache = diskCache ??
            DiskCache(
              maxBytes: SmartImageConfig.instance.maxDiskCacheBytes,
              maxAge: SmartImageConfig.instance.maxDiskCacheAge,
            );

  static SmartImageCache _instance = SmartImageCache();

  /// The active global singleton instance of [SmartImageCache].
  static SmartImageCache get instance => _instance;

  /// Sets a custom or mock instance for testing or dependency injection.
  static void setInstance(SmartImageCache cache) {
    _instance = cache;
  }

  /// Checks if an image is present in memory or on disk.
  Future<bool> contains(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) async {
    final key = CacheKey.generate(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
    if (memoryCache.contains(key)) return true;
    return diskCache.contains(key);
  }

  /// Synchronously checks if an image is in memory cache.
  bool containsInMemory(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) {
    final key = CacheKey.generate(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
    return memoryCache.contains(key);
  }

  /// Gets image data from memory cache, or from disk if not in memory.
  /// If loaded from disk, automatically populates the memory cache.
  Future<Uint8List?> get(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) async {
    final key = CacheKey.generate(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );

    // 1. Memory lookup
    final memBytes = memoryCache.get(key);
    if (memBytes != null) return memBytes;

    // 2. Disk lookup
    final diskBytes = await diskCache.get(key);
    if (diskBytes != null) {
      memoryCache.put(key, diskBytes);
      return diskBytes;
    }

    return null;
  }

  /// Stores image bytes in memory cache and optionally in disk cache.
  Future<void> put(
    String url,
    Uint8List bytes, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
    bool saveToDisk = true,
    String? etag,
    String? lastModified,
  }) async {
    final key = CacheKey.generate(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );

    memoryCache.put(key, bytes);

    if (saveToDisk) {
      final isAuth = CacheKey.hasAuthHeaders(headers);
      final allowAuthDisk = SmartImageConfig.instance.cacheAuthenticatedImagesToDisk;
      if (!isAuth || allowAuthDisk) {
        await diskCache.put(
          key,
          bytes,
          etag: etag,
          lastModified: lastModified,
        );
      }
    }
  }

  /// Removes an image from both memory and disk caches.
  Future<void> remove(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) async {
    final key = CacheKey.generate(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
    memoryCache.remove(key);
    await diskCache.remove(key);
  }

  /// Clears both memory and disk caches.
  static Future<void> clear() async {
    await _instance.clearAll();
  }

  /// Clears only the in-memory cache.
  static void clearMemory() {
    _instance.memoryCache.clear();
  }

  /// Clears only the persistent disk cache.
  static Future<void> clearDisk() async {
    await _instance.diskCache.clear();
  }

  /// Clears all caches on this instance.
  Future<void> clearAll() async {
    memoryCache.clear();
    await diskCache.clear();
  }

  /// Gets the total disk cache size in bytes.
  static Future<int> getSize() async {
    return _instance.diskCache.getSizeInBytes();
  }
}
