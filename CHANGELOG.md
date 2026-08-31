# Changelog

All notable changes to this project will be documented in this file.

## 1.0.0

* Initial stable release of `flutter_smart_image`.
* Core `SmartImage` widget supporting Network, Asset, File, and Memory sources.
* Two-tier LRU memory cache and persistent atomic disk cache.
* Concurrency-controlled in-flight request deduplication.
* Exponential backoff retries with status code filtering.
* Smooth fade, scale, and fade-scale image transitions.
* Progressive blur-up thumbnail loading (`placeholderUrl`).
* Decode dimension optimization (`cacheWidth`, `cacheHeight`).
* Built-in lightweight shimmer placeholder.
* Custom `loadingBuilder`, `placeholderBuilder`, and `errorBuilder` with manual retry.
* Cache policies: `cacheFirst`, `networkFirst`, `networkOnly`, `cacheOnly`, `noCache`.
* Ahead-of-time prefetching (`SmartImage.prefetch`).
* Secure isolated caching for authenticated requests with headers.
* Accessibility semantics support.
* Global configuration (`SmartImageConfig`) and subtree theming (`SmartImageTheme`).
* 10-screen example application.
* Unit and widget test suite.
