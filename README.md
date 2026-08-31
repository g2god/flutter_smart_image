# flutter_smart_image

[![pub package](https://img.shields.io/pub/v/flutter_smart_image.svg)](https://pub.dev/packages/flutter_smart_image)
[![license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-%3E%3D3.3.0-02569B?logo=flutter)](https://flutter.dev)

A **production-ready, high-performance Flutter image widget** designed to solve the real-world challenges of image handling in mobile, desktop, and web applications.

---

## 🚀 Why `flutter_smart_image`?

Displaying images in real-world Flutter applications frequently requires writing hundreds of lines of boilerplate for:
* Checking and writing in-memory and persistent disk caches
* Handling slow connections, timeouts, and automatic exponential backoff retries
* Preventing UI flicker and blank pops with smooth transitions
* Deduplicating simultaneous in-flight network requests
* Resizing and downsampling large photos during decoding to avoid memory blowups
* Isolating private user images in cache when authenticated
* Managing offline cache fallbacks and fast-scrolling list cancellations

`flutter_smart_image` encapsulates all of this production architecture behind an intuitive, single-line API.

```dart
// Basic one-liner
SmartImage(url: 'https://example.com/photo.jpg')
```

---

## 📦 Features

* 🚀 **Universal Source Support**: Remote URLs, local Assets, Files, and Memory byte buffers.
* ⚡ **Two-Tier LRU Caching**: High-speed in-memory LRU cache + persistent atomic disk cache.
* 🛡️ **Race-Condition Proof Lifecycle**: Generation tokening ensures rapid URL switches always show the latest requested image.
* 🔀 **In-Flight Request Deduplication**: Multiple simultaneous widgets requesting the exact same URL share a single download.
* 🔄 **Exponential Backoff Retries**: Configurable automatic retry attempts with intelligent 4xx client-error filtering.
* 🎨 **Smooth Transitions**: Built-in fade, scale, and fade-scale transitions without white flashes.
* 🖼️ **Progressive Blur-Up Loading**: Supports low-resolution thumbnail preview placeholders.
* 📐 **GPU Memory Optimization**: Target decoding with `cacheWidth` and `cacheHeight` prevents out-of-memory crashes on massive images.
* 🔒 **Secure Authenticated Caching**: User-isolated cache keys for private authorization headers.
* 📴 **Offline-First Resilience**: Five flexible cache policies including `cacheFirst`, `networkFirst`, and `cacheOnly`.
* 🪄 **Ahead-of-Time Prefetching**: Concurrency-controlled prefetch queue for carousels and feeds.
* ♿ **Accessibility Ready**: Built-in semantics labeling and decoration masking.
* 🎨 **Global & Subtree Theming**: `SmartImageConfig` and `SmartImageTheme`.

---

## 🛠️ Architecture

```text
               SmartImage Widget
                       │
                       ▼
              SmartImageController
                       │
       ┌───────────────┴───────────────┐
       ▼                               ▼
 ImageLoader                    PrefetchManager
       │
 ┌─────┴───────────────────────────────┬───────────────────┐
 ▼                                     ▼                   ▼
MemoryCache (LRU)              DiskCache (Atomic)    NetworkImageLoader
                                                           │
                                             ┌─────────────┴─────────────┐
                                             ▼                           ▼
                                    RequestDeduplicator             RetryPolicy
```

---

## 📥 Installation

Add `flutter_smart_image` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_smart_image: ^1.0.0
```

Then run:

```bash
flutter pub get
```

Import the package:

```dart
import 'package:flutter_smart_image/flutter_smart_image.dart';
```

---

## 📖 Usage Guide

### 1. Basic Network Image

```dart
SmartImage(
  url: 'https://picsum.photos/id/10/600/400',
  width: 200,
  height: 150,
  fit: BoxFit.cover,
  borderRadius: BorderRadius.circular(12),
)
```

### 2. Supported Image Sources

```dart
// Network URL
SmartImage.network('https://example.com/avatar.png')

// Asset Image
SmartImage.asset('assets/images/logo.png')

// File Image
SmartImage.file(File('/path/to/image.jpg'))

// Memory Bytes
SmartImage.memory(imageUint8Bytes)
```

> **Note:** Conflicting source declarations (e.g. passing both `url` and `asset`) are validated at compile and runtime to prevent ambiguous states.

---

### 3. Circular Avatars and Custom Shapes

```dart
SmartImage(
  url: 'https://example.com/avatar.jpg',
  shape: SmartImageShape.circle,
  width: 64,
  height: 64,
)
```

Both placeholder, error widget, and loaded image are clipped inside the same geometric bounds.

---

### 4. Custom Loading & Byte Progress

```dart
SmartImage(
  url: imageUrl,
  loadingBuilder: (context, progress) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(value: progress?.progress),
          const SizedBox(height: 8),
          Text(progress?.percentageText ?? 'Loading...'),
        ],
      ),
    );
  },
)
```

---

### 5. Custom Error Handling & Manual Retry

```dart
SmartImage(
  url: imageUrl,
  errorBuilder: (context, error, retry) {
    return Container(
      color: Colors.red.shade50,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(height: 4),
          const Text('Failed to load image', style: TextStyle(fontSize: 12)),
          TextButton(
            onPressed: retry,
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  },
)
```

---

### 6. Cache Policies

Control cache lookups via `SmartImageCachePolicy`:

| Policy | Behavior |
| :--- | :--- |
| `cacheFirst` *(default)* | Look up in memory & disk cache. If missing, download from network and cache. |
| `networkFirst` | Attempt network download first. If offline/failed, fallback to cache. |
| `networkOnly` | Always download from network; bypass cache reading (updates cache on success). |
| `cacheOnly` | Only read from local cache. Produces error if not cached (zero network requests). |
| `noCache` | Completely bypasses memory and disk cache reading and writing. |

```dart
SmartImage(
  url: imageUrl,
  cachePolicy: SmartImageCachePolicy.networkFirst,
)
```

---

### 7. Progressive Blur-Up (Thumbnail Placeholder)

```dart
SmartImage(
  url: 'https://example.com/high_res_photo.jpg',
  placeholderUrl: 'https://example.com/low_res_thumbnail.jpg',
  transitionDuration: const Duration(milliseconds: 500),
)
```

---

### 8. Image Downsampling & GPU Optimization

When rendering high-resolution images (e.g. 4000×3000) inside small UI containers (e.g. 150×150), specify `cacheWidth` or `cacheHeight` to downsample during decoding:

```dart
SmartImage(
  url: largeImageUrl,
  width: 150,
  height: 150,
  cacheWidth: 300, // Decodes at 300px for 2x retina display
)
```

---

### 9. Ahead-of-Time Prefetching

Prefetch upcoming images in carousels, lists, or screen transitions with bounded concurrency:

```dart
// Prefetch multiple URLs
await SmartImage.prefetch(context, [
  'https://example.com/slide1.jpg',
  'https://example.com/slide2.jpg',
  'https://example.com/slide3.jpg',
]);

// Prefetch a single URL without context
await SmartImage.prefetchUrl('https://example.com/next_screen_banner.jpg');
```

---

### 10. Cache Management API

Inspect, query, and clear cache programmatically:

```dart
// Check if URL is cached
final isCached = await SmartImageCache.instance.contains(url);

// Check if image is currently in memory
final inMemory = SmartImageCache.instance.containsInMemory(url);

// Total disk cache usage in bytes
final sizeInBytes = await SmartImageCache.getSize();

// Remove a specific image
await SmartImageCache.instance.remove(url);

// Clear only in-memory cache
SmartImageCache.clearMemory();

// Clear only disk cache
await SmartImageCache.clearDisk();

// Clear everything
await SmartImageCache.clear();
```

---

### 11. Custom Authentication & Headers

```dart
SmartImage(
  url: 'https://api.example.com/user/private_avatar.png',
  headers: {
    'Authorization': 'Bearer user_jwt_token',
    'X-Custom-Tenant': 'tenant_123',
  },
)
```

> **Security Guarantee:** Authenticated request headers generate an isolated cache key digest. This prevents User A's private media from ever being served to User B across shared caches.

---

### 12. Application-Wide Theming

Apply visual defaults across your entire app using `SmartImageTheme`:

```dart
SmartImageTheme(
  data: SmartImageThemeData(
    borderRadius: BorderRadius.circular(12),
    transitionDuration: const Duration(milliseconds: 300),
    placeholderColor: Colors.grey.shade200,
    fit: BoxFit.cover,
  ),
  child: MaterialApp(...),
)
```

---

### 13. Global Configuration

Customize global cache sizes, retry limits, and network timeouts:

```dart
SmartImageConfig.setInstance(
  SmartImageConfig(
    maxMemoryCacheBytes: 150 * 1024 * 1024, // 150 MB memory cache
    maxDiskCacheBytes: 500 * 1024 * 1024,   // 500 MB disk cache
    maxDiskCacheAge: const Duration(days: 60),
    defaultTimeout: const Duration(seconds: 20),
    defaultRetryCount: 3,
  ),
);
```

---

## 📱 Example Application

An interactive 10-screen showcase app is included in the `example/` directory demonstrating:

1. **Basic Usage & Fits** (`BoxFit.cover`, `contain`, `fill`, etc.)
2. **Avatars & Shapes** (Circle mode, custom corner radiuses, online status badges)
3. **High-Performance Grid** (100+ images with caching & memory downsampling)
4. **Feed & Fast Scrolling** (ListView with auto unmount cancellation)
5. **Error & Manual Retry** (Broken URLs and retry callbacks)
6. **Loading & Progress Tracking** (Streaming byte counters & percentages)
7. **Cache Dashboard** (Policy switcher and memory/disk clear controls)
8. **Progressive Blur-Up** (Thumbnail placeholder to full-res image)
9. **Carousel & Prefetching** (Automatic ahead-of-time slide prefetching)
10. **Authenticated Images** (Private auth headers & isolated cache keys)

To run the example app:

```bash
cd example
flutter run
```

---

## 🧪 Testing

The package includes comprehensive unit and widget tests covering:

* LRU memory cache evictions and byte constraints
* Persistent disk cache atomic writes and metadata parsing
* Request deduplication concurrency pools
* Exponential backoff retry policies
* Race conditions on rapid URL changes
* Previous image retention (`keepPreviousImage: true`)
* Safe cancellation on widget disposal

To run the test suite:

```bash
flutter test
```

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
