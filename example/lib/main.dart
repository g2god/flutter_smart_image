import 'package:flutter/material.dart';
import 'package:flutter_smart_image/flutter_smart_image.dart';

void main() {
  runApp(const SmartImageDemoApp());
}

class SmartImageDemoApp extends StatefulWidget {
  const SmartImageDemoApp({super.key});

  @override
  State<SmartImageDemoApp> createState() => _SmartImageDemoAppState();
}

class _SmartImageDemoAppState extends State<SmartImageDemoApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_smart_image Showcase',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: ShowcaseHomeScreen(
        onToggleTheme: () {
          setState(() {
            _themeMode = _themeMode == ThemeMode.light
                ? ThemeMode.dark
                : ThemeMode.light;
          });
        },
      ),
    );
  }
}

class ShowcaseHomeScreen extends StatelessWidget {
  final VoidCallback onToggleTheme;

  const ShowcaseHomeScreen({super.key, required this.onToggleTheme});

  static const List<_DemoScreenItem> _screens = [
    _DemoScreenItem(
      title: '1. Basic Usage & Fits',
      subtitle: 'Network images, dimensions, alignment, and BoxFit modes',
      icon: Icons.image_outlined,
      builder: _buildBasicScreen,
    ),
    _DemoScreenItem(
      title: '2. Avatars & Shapes',
      subtitle: 'Circle mode, rounded corners, status badges',
      icon: Icons.account_circle_outlined,
      builder: _buildAvatarScreen,
    ),
    _DemoScreenItem(
      title: '3. High-Performance Grid',
      subtitle: '100+ images with downsampling & disk caching',
      icon: Icons.grid_view_rounded,
      builder: _buildGridScreen,
    ),
    _DemoScreenItem(
      title: '4. Feed & Fast Scrolling',
      subtitle: 'Smooth feed ListView with auto cancellation on unmount',
      icon: Icons.dynamic_feed_rounded,
      builder: _buildFeedScreen,
    ),
    _DemoScreenItem(
      title: '5. Error & Manual Retry',
      subtitle: 'Broken URLs, error widgets, and interactive retry callback',
      icon: Icons.error_outline_rounded,
      builder: _buildErrorScreen,
    ),
    _DemoScreenItem(
      title: '6. Loading & Progress Tracking',
      subtitle: 'Streaming download progress bytes and percentages',
      icon: Icons.downloading_rounded,
      builder: _buildProgressScreen,
    ),
    _DemoScreenItem(
      title: '7. Cache Dashboard & Policies',
      subtitle: 'Cache statistics, policies, and manual purge actions',
      icon: Icons.storage_rounded,
      builder: _buildCacheScreen,
    ),
    _DemoScreenItem(
      title: '8. Progressive Blur-Up',
      subtitle: 'Low-res thumbnail placeholder fading to sharp full-res image',
      icon: Icons.blur_on_rounded,
      builder: _buildProgressiveScreen,
    ),
    _DemoScreenItem(
      title: '9. Carousel & Prefetching',
      subtitle: 'Ahead-of-time prefetching for instant next-slide displays',
      icon: Icons.view_carousel_rounded,
      builder: _buildPrefetchScreen,
    ),
    _DemoScreenItem(
      title: '10. Authenticated Images',
      subtitle: 'Custom request headers and isolated private caching',
      icon: Icons.lock_outline_rounded,
      builder: _buildAuthScreen,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'flutter_smart_image',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            tooltip: 'Toggle Dark Mode',
            onPressed: onToggleTheme,
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: _screens.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _screens[index];
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: theme.colorScheme.outlineVariant.withAlpha(80),
              ),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer.withAlpha(
                  120,
                ),
                foregroundColor: theme.colorScheme.primary,
                child: Icon(item.icon),
              ),
              title: Text(
                item.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                item.subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => Scaffold(
                      appBar: AppBar(title: Text(item.title)),
                      body: item.builder(context),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _DemoScreenItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function(BuildContext) builder;

  const _DemoScreenItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });
}

// ----------------------------------------------------------------------------
// Screen 1: Basic Usage & Fits
// ----------------------------------------------------------------------------
Widget _buildBasicScreen(BuildContext context) {
  const testUrl = 'https://picsum.photos/id/10/600/400';

  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Default SmartImage (One-liner):',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      SmartImage(
        url: testUrl,
        height: 180,
        borderRadius: BorderRadius.circular(12),
      ),
      const SizedBox(height: 24),
      const Text(
        'BoxFit Variations:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _buildFitBox('cover', testUrl, BoxFit.cover),
          _buildFitBox('contain', testUrl, BoxFit.contain),
          _buildFitBox('fill', testUrl, BoxFit.fill),
          _buildFitBox('fitWidth', testUrl, BoxFit.fitWidth),
          _buildFitBox('fitHeight', testUrl, BoxFit.fitHeight),
          _buildFitBox('scaleDown', testUrl, BoxFit.scaleDown),
        ],
      ),
    ],
  );
}

Widget _buildFitBox(String label, String url, BoxFit fit) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 105,
        height: 85,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: SmartImage(url: url, fit: fit),
        ),
      ),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ],
  );
}

// ----------------------------------------------------------------------------
// Screen 2: Avatars & Shapes
// ----------------------------------------------------------------------------
Widget _buildAvatarScreen(BuildContext context) {
  const avatarUrl = 'https://picsum.photos/id/64/300/300';

  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Circular Avatars (SmartImageShape.circle):',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const SmartImage(
            url: avatarUrl,
            shape: SmartImageShape.circle,
            width: 48,
            height: 48,
          ),
          const SmartImage(
            url: avatarUrl,
            shape: SmartImageShape.circle,
            width: 72,
            height: 72,
          ),
          Stack(
            children: [
              const SmartImage(
                url: avatarUrl,
                shape: SmartImageShape.circle,
                width: 96,
                height: 96,
              ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 32),
      const Text(
        'Rounded Corners with Borders:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          SmartImage(
            url: 'https://picsum.photos/id/1025/300/300',
            width: 80,
            height: 80,
            borderRadius: BorderRadius.circular(8),
          ),
          SmartImage(
            url: 'https://picsum.photos/id/1025/300/300',
            width: 80,
            height: 80,
            borderRadius: BorderRadius.circular(20),
          ),
          SmartImage(
            url: 'https://picsum.photos/id/1025/300/300',
            width: 80,
            height: 80,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
          ),
        ],
      ),
    ],
  );
}

// ----------------------------------------------------------------------------
// Screen 3: High-Performance Grid (100+ images)
// ----------------------------------------------------------------------------
Widget _buildGridScreen(BuildContext context) {
  return GridView.builder(
    padding: const EdgeInsets.all(8),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
    ),
    itemCount: 120,
    itemBuilder: (context, index) {
      final id = (index % 50) + 10;
      return SmartImage(
        url: 'https://picsum.photos/id/$id/400/400',
        borderRadius: BorderRadius.circular(8),
        cacheWidth: 150, // Optimize decode GPU memory
        cacheHeight: 150,
      );
    },
  );
}

// ----------------------------------------------------------------------------
// Screen 4: Feed & Rapid Scrolling
// ----------------------------------------------------------------------------
Widget _buildFeedScreen(BuildContext context) {
  return ListView.builder(
    padding: const EdgeInsets.symmetric(vertical: 8),
    itemCount: 40,
    itemBuilder: (context, index) {
      final imageId = (index * 3 % 60) + 20;
      final avatarId = (index % 20) + 60;

      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: SmartImage(
                url: 'https://picsum.photos/id/$avatarId/150/150',
                shape: SmartImageShape.circle,
                width: 40,
                height: 40,
                cacheWidth: 80,
                cacheHeight: 80,
              ),
              title: Text(
                'User #$index',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${index + 1} hours ago'),
              trailing: const Icon(Icons.more_horiz),
            ),
            SmartImage(
              url: 'https://picsum.photos/id/$imageId/800/600',
              height: 220,
              fit: BoxFit.cover,
              cacheWidth: 400,
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.favorite_border, size: 22),
                  const SizedBox(width: 16),
                  const Icon(Icons.chat_bubble_outline, size: 22),
                  const SizedBox(width: 16),
                  const Icon(Icons.share_outlined, size: 22),
                  const Spacer(),
                  Text(
                    '${(index + 1) * 34} likes',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ----------------------------------------------------------------------------
// Screen 5: Error & Manual Retry
// ----------------------------------------------------------------------------
Widget _buildErrorScreen(BuildContext context) {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Broken Image URL with Default Error Widget:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      const SmartImage(
        url: 'https://invalid-non-existent-domain.com/broken_photo.jpg',
        height: 140,
        retryCount: 1,
      ),
      const SizedBox(height: 28),
      const Text(
        'Custom Error Builder with Retry Action:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      SmartImage(
        url: 'https://httpstat.us/500',
        height: 160,
        retryCount: 0,
        borderRadius: BorderRadius.circular(12),
        errorBuilder: (context, error, retry) {
          return Container(
            color: Colors.red.withAlpha(25),
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: Colors.redAccent,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Network error: $error',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.redAccent,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: retry,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ],
  );
}

// ----------------------------------------------------------------------------
// Screen 6: Slow Network & Progress Tracking
// ----------------------------------------------------------------------------
Widget _buildProgressScreen(BuildContext context) {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'High-Resolution Image with Custom Progress Indicator:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      SmartImage(
        url: 'https://picsum.photos/id/1015/1200/800',
        height: 240,
        cachePolicy: SmartImageCachePolicy.networkFirst,
        borderRadius: BorderRadius.circular(16),
        loadingBuilder: (context, progress) {
          final p = progress?.progress;
          final loaded = progress?.cumulativeBytesLoaded ?? 0;
          final total = progress?.expectedTotalBytes;

          return Container(
            color: Colors.grey.withAlpha(30),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(value: p),
                const SizedBox(height: 12),
                Text(
                  p != null
                      ? '${(p * 100).toStringAsFixed(0)}% ($loaded / $total bytes)'
                      : 'Downloading image ($loaded bytes)...',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    ],
  );
}

// ----------------------------------------------------------------------------
// Screen 7: Cache Dashboard & Policies
// ----------------------------------------------------------------------------
class _CacheScreenStateful extends StatefulWidget {
  const _CacheScreenStateful();

  @override
  State<_CacheScreenStateful> createState() => _CacheScreenStatefulState();
}

class _CacheScreenStatefulState extends State<_CacheScreenStateful> {
  int _diskBytes = 0;
  int _memoryCount = 0;
  SmartImageCachePolicy _selectedPolicy = SmartImageCachePolicy.cacheFirst;

  @override
  void initState() {
    super.initState();
    _refreshStats();
  }

  Future<void> _refreshStats() async {
    final size = await SmartImageCache.getSize();
    setState(() {
      _diskBytes = size;
      _memoryCount = SmartImageCache.instance.memoryCache.count;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cache Statistics',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Divider(),
                Text('Memory Cache Entries: $_memoryCount'),
                Text(
                  'Disk Cache Size: ${(_diskBytes / 1024).toStringAsFixed(1)} KB',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        SmartImageCache.clearMemory();
                        _refreshStats();
                      },
                      child: const Text('Clear Memory'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        await SmartImageCache.clearDisk();
                        await _refreshStats();
                      },
                      child: const Text('Clear Disk'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Test Cache Policy:',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        DropdownButton<SmartImageCachePolicy>(
          value: _selectedPolicy,
          isExpanded: true,
          items: SmartImageCachePolicy.values.map((p) {
            return DropdownMenuItem(value: p, child: Text(p.name));
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedPolicy = val);
          },
        ),
        const SizedBox(height: 12),
        SmartImage(
          url: 'https://picsum.photos/id/1020/600/400',
          height: 180,
          cachePolicy: _selectedPolicy,
          borderRadius: BorderRadius.circular(12),
        ),
      ],
    );
  }
}

Widget _buildCacheScreen(BuildContext context) => const _CacheScreenStateful();

// ----------------------------------------------------------------------------
// Screen 8: Progressive Blur-Up (Thumbnail -> Full-res)
// ----------------------------------------------------------------------------
Widget _buildProgressiveScreen(BuildContext context) {
  const thumbUrl = 'https://picsum.photos/id/1040/50/30';
  const fullUrl = 'https://picsum.photos/id/1040/1200/800';

  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Progressive Blur-Up Placeholder:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      const Text(
        'Loads low-resolution thumbnail first, smoothly fading to full-resolution once downloaded.',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      ),
      const SizedBox(height: 16),
      SmartImage(
        url: fullUrl,
        placeholderUrl: thumbUrl,
        height: 240,
        borderRadius: BorderRadius.circular(16),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    ],
  );
}

// ----------------------------------------------------------------------------
// Screen 9: Carousel & Prefetching
// ----------------------------------------------------------------------------
class _CarouselScreenStateful extends StatefulWidget {
  const _CarouselScreenStateful();

  @override
  State<_CarouselScreenStateful> createState() =>
      _CarouselScreenStatefulState();
}

class _CarouselScreenStatefulState extends State<_CarouselScreenStateful> {
  final PageController _pageController = PageController();
  final List<String> _imageUrls = List.generate(
    10,
    (i) => 'https://picsum.photos/id/${i + 30}/700/500',
  );
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Prefetch first 3 slides ahead of time
    SmartImage.prefetch(context, _imageUrls.take(3).toList());
  }

  void _onPageChanged(int index) {
    setState(() => _currentIndex = index);
    // Prefetch next 2 upcoming slides
    if (index + 2 < _imageUrls.length) {
      SmartImage.prefetch(context, [
        _imageUrls[index + 1],
        _imageUrls[index + 2],
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Swipe Carousel with Automatic Ahead-of-Time Prefetching',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 260,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            itemCount: _imageUrls.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SmartImage(
                  url: _imageUrls[index],
                  borderRadius: BorderRadius.circular(16),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Text('Slide ${_currentIndex + 1} of ${_imageUrls.length}'),
      ],
    );
  }
}

Widget _buildPrefetchScreen(BuildContext context) =>
    const _CarouselScreenStateful();

// ----------------------------------------------------------------------------
// Screen 10: Authenticated Images
// ----------------------------------------------------------------------------
Widget _buildAuthScreen(BuildContext context) {
  return ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const Text(
        'Authenticated Request with Custom Headers:',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      const Text(
        'Custom authorization headers are sent with the request and isolated in cache keys to prevent cross-user leakage.',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      ),
      const SizedBox(height: 16),
      SmartImage(
        url: 'https://picsum.photos/id/1060/600/400',
        headers: const {
          'Authorization': 'Bearer sample_secret_jwt_token_12345',
          'X-Custom-App-Id': 'smart_image_demo',
        },
        height: 200,
        borderRadius: BorderRadius.circular(16),
      ),
    ],
  );
}
