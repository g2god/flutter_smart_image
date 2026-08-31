/// Strategy controlling how images are looked up and retrieved.
enum SmartImageCachePolicy {
  /// Check memory and disk cache first. If found, return cached data immediately.
  /// If missing or expired, fetch from network and save to cache.
  cacheFirst,

  /// Attempt network fetch first. If successful, update cache and display.
  /// If network request fails (e.g. offline), fall back to cached data if available.
  networkFirst,

  /// Only fetch from network; do not read from cache. Update cache if successful.
  networkOnly,

  /// Only read from local cache. Do not make network requests.
  /// If not cached, produces an error state.
  cacheOnly,

  /// Bypass cache completely. Never read from or write to memory/disk cache.
  noCache,
}
