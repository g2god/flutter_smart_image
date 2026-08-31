import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../animation/image_transition.dart';
import '../loading/prefetch_manager.dart';
import '../models/smart_image_cache_policy.dart';
import '../models/smart_image_config.dart';
import '../models/smart_image_progress.dart';
import '../models/smart_image_shape.dart';
import '../models/smart_image_source.dart';
import '../models/smart_image_transition.dart';
import '../retry/retry_policy.dart';
import '../theme/smart_image_theme.dart';
import 'shimmer_placeholder.dart';
import 'smart_image_controller.dart';

/// Builder signature for custom loading indicators with byte progress.
typedef SmartImageLoadingBuilder = Widget Function(
  BuildContext context,
  SmartImageProgress? progress,
);

/// Builder signature for custom placeholder widgets.
typedef SmartImagePlaceholderBuilder = Widget Function(BuildContext context);

/// Builder signature for custom error widgets with a retry callback.
typedef SmartImageErrorBuilder = Widget Function(
  BuildContext context,
  Object error,
  VoidCallback retry,
);

/// A production-ready, high-performance Flutter widget for displaying local and network images.
///
/// Handles caching, request deduplication, retries, placeholders, smooth transitions,
/// downsampled decoding, and accessibility.
class SmartImage extends StatefulWidget {
  /// Remote network image URL.
  final String? url;

  /// Local asset image path.
  final String? asset;

  /// Local file instance.
  final File? file;

  /// In-memory image byte data.
  final Uint8List? bytes;

  /// Explicit custom image source.
  final SmartImageSource? source;

  /// Optional low-resolution network URL or asset for progressive blur-up loading.
  final String? placeholderUrl;

  /// Optional static placeholder widget displayed while loading.
  final Widget? placeholder;

  /// Optional builder returning a placeholder widget.
  final SmartImagePlaceholderBuilder? placeholderBuilder;

  /// Optional builder returning a custom loading widget with download progress info.
  final SmartImageLoadingBuilder? loadingBuilder;

  /// Optional static widget shown if image loading fails.
  final Widget? errorWidget;

  /// Optional builder returning a custom error widget with error object and retry callback.
  final SmartImageErrorBuilder? errorBuilder;

  /// How the image should be inscribed into the box. Default: [BoxFit.cover].
  final BoxFit fit;

  /// Alignment of the image within its bounds. Default: [Alignment.center].
  final Alignment alignment;

  /// Desired render width.
  final double? width;

  /// Desired render height.
  final double? height;

  /// Optional border radius for rounded rectangular clipping.
  final BorderRadius? borderRadius;

  /// Visual container shape. Default: [SmartImageShape.rectangle].
  final SmartImageShape shape;

  /// Transition animation style between placeholder and loaded image. Default: [SmartImageTransition.fade].
  final SmartImageTransition? transition;

  /// Duration of the transition animation. Default: 250ms.
  final Duration? transitionDuration;

  /// Animation curve for the transition. Default: [Curves.easeOut].
  final Curve? transitionCurve;

  /// Cache lookup and persistence strategy. Default: [SmartImageCachePolicy.cacheFirst].
  final SmartImageCachePolicy? cachePolicy;

  /// Number of automatic retry attempts on failure. Default: 2.
  final int? retryCount;

  /// Base delay for exponential backoff retries. Default: 500ms.
  final Duration? retryDelay;

  /// Custom HTTP headers (e.g. for authentication).
  final Map<String, String>? headers;

  /// Target width to decode the image to, optimizing GPU memory consumption.
  final int? cacheWidth;

  /// Target height to decode the image to, optimizing GPU memory consumption.
  final int? cacheHeight;

  /// Keeps the previous image visible while a new URL is downloading. Default: false.
  final bool keepPreviousImage;

  /// Accessibility semantic label.
  final String? semanticLabel;

  /// Whether to exclude this image from accessibility semantics. Default: false.
  final bool excludeFromSemantics;

  /// Base background color for the default placeholder box.
  final Color? placeholderColor;

  const SmartImage({
    super.key,
    this.url,
    this.asset,
    this.file,
    this.bytes,
    this.source,
    this.placeholderUrl,
    this.placeholder,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.errorWidget,
    this.errorBuilder,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = SmartImageShape.rectangle,
    this.transition,
    this.transitionDuration,
    this.transitionCurve,
    this.cachePolicy,
    this.retryCount,
    this.retryDelay,
    this.headers,
    this.cacheWidth,
    this.cacheHeight,
    this.keepPreviousImage = false,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.placeholderColor,
  }) : assert(
          (url != null ? 1 : 0) +
                  (asset != null ? 1 : 0) +
                  (file != null ? 1 : 0) +
                  (bytes != null ? 1 : 0) +
                  (source != null ? 1 : 0) ==
              1,
          'Exactly one image source must be provided (url, asset, file, bytes, or source).',
        );

  /// Network image constructor.
  const SmartImage.network(
    String this.url, {
    super.key,
    this.placeholderUrl,
    this.placeholder,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.errorWidget,
    this.errorBuilder,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = SmartImageShape.rectangle,
    this.transition,
    this.transitionDuration,
    this.transitionCurve,
    this.cachePolicy,
    this.retryCount,
    this.retryDelay,
    this.headers,
    this.cacheWidth,
    this.cacheHeight,
    this.keepPreviousImage = false,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.placeholderColor,
  })  : asset = null,
        file = null,
        bytes = null,
        source = null;

  /// Asset image constructor.
  const SmartImage.asset(
    String this.asset, {
    super.key,
    this.placeholder,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.errorWidget,
    this.errorBuilder,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = SmartImageShape.rectangle,
    this.transition,
    this.transitionDuration,
    this.transitionCurve,
    this.cacheWidth,
    this.cacheHeight,
    this.keepPreviousImage = false,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.placeholderColor,
  })  : url = null,
        file = null,
        bytes = null,
        source = null,
        placeholderUrl = null,
        cachePolicy = null,
        retryCount = null,
        retryDelay = null,
        headers = null;

  /// Local file image constructor.
  const SmartImage.file(
    File this.file, {
    super.key,
    this.placeholder,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.errorWidget,
    this.errorBuilder,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = SmartImageShape.rectangle,
    this.transition,
    this.transitionDuration,
    this.transitionCurve,
    this.cacheWidth,
    this.cacheHeight,
    this.keepPreviousImage = false,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.placeholderColor,
  })  : url = null,
        asset = null,
        bytes = null,
        source = null,
        placeholderUrl = null,
        cachePolicy = null,
        retryCount = null,
        retryDelay = null,
        headers = null;

  /// In-memory byte image constructor.
  const SmartImage.memory(
    Uint8List this.bytes, {
    super.key,
    this.placeholder,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.errorWidget,
    this.errorBuilder,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = SmartImageShape.rectangle,
    this.transition,
    this.transitionDuration,
    this.transitionCurve,
    this.cacheWidth,
    this.cacheHeight,
    this.keepPreviousImage = false,
    this.semanticLabel,
    this.excludeFromSemantics = false,
    this.placeholderColor,
  })  : url = null,
        asset = null,
        file = null,
        source = null,
        placeholderUrl = null,
        cachePolicy = null,
        retryCount = null,
        retryDelay = null,
        headers = null;

  /// Prefetches a list of URLs ahead of time.
  static Future<void> prefetch(
    BuildContext context,
    List<String> urls, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) {
    return PrefetchManager.instance.prefetchWithContext(
      context,
      urls,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
  }

  /// Prefetches a single URL without requiring a [BuildContext].
  static Future<void> prefetchUrl(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) {
    return PrefetchManager.instance.prefetchUrl(
      url,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
  }

  @override
  State<SmartImage> createState() => _SmartImageState();
}

class _SmartImageState extends State<SmartImage>
    with SingleTickerProviderStateMixin {
  late SmartImageController _controller;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _initAnimationController();
    _initImageController();
    _controller.load();
  }

  void _initAnimationController() {
    final duration = widget.transitionDuration ??
        SmartImageConfig.instance.defaultTransitionDuration;
    _animationController = AnimationController(
      vsync: this,
      duration: duration,
    );
  }

  SmartImageSource _resolveSource() {
    if (widget.source != null) return widget.source!;
    if (widget.url != null) {
      return NetworkImageSource(url: widget.url!, headers: widget.headers);
    }
    if (widget.asset != null) {
      return AssetImageSource(asset: widget.asset!);
    }
    if (widget.file != null) {
      return FileImageSource(file: widget.file!);
    }
    if (widget.bytes != null) {
      return MemoryImageSource(bytes: widget.bytes!);
    }
    throw StateError('No valid image source provided.');
  }

  SmartImageSource? _resolvePlaceholderSource() {
    if (widget.placeholderUrl != null && widget.placeholderUrl!.isNotEmpty) {
      return NetworkImageSource(url: widget.placeholderUrl!);
    }
    return null;
  }

  void _initImageController() {
    _controller = SmartImageController(
      source: _resolveSource(),
      placeholderSource: _resolvePlaceholderSource(),
      cachePolicy: widget.cachePolicy ??
          SmartImageConfig.instance.defaultCachePolicy,
      retryPolicy: RetryPolicy(
        maxRetries: widget.retryCount ??
            SmartImageConfig.instance.defaultRetryCount,
        baseDelay: widget.retryDelay ??
            SmartImageConfig.instance.defaultRetryDelay,
      ),
      timeout: SmartImageConfig.instance.defaultTimeout,
      cacheWidth: widget.cacheWidth,
      cacheHeight: widget.cacheHeight,
      keepPreviousImage: widget.keepPreviousImage,
    );

    _controller.addListener(_onControllerStateChanged);
  }

  void _onControllerStateChanged() {
    if (!mounted) return;
    if (_controller.state.isSuccess) {
      if (_controller.state.fromMemoryCache) {
        // Already available in memory; display immediately without fade delay
        _animationController.value = 1.0;
      } else {
        _animationController.forward(from: 0.0);
      }
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(SmartImage oldWidget) {
    super.didUpdateWidget(oldWidget);

    final duration = widget.transitionDuration ??
        SmartImageConfig.instance.defaultTransitionDuration;
    if (_animationController.duration != duration) {
      _animationController.duration = duration;
    }

    _controller.update(
      source: _resolveSource(),
      placeholderSource: _resolvePlaceholderSource(),
      cachePolicy: widget.cachePolicy ??
          SmartImageConfig.instance.defaultCachePolicy,
      retryPolicy: RetryPolicy(
        maxRetries: widget.retryCount ??
            SmartImageConfig.instance.defaultRetryCount,
        baseDelay: widget.retryDelay ??
            SmartImageConfig.instance.defaultRetryDelay,
      ),
      timeout: SmartImageConfig.instance.defaultTimeout,
      cacheWidth: widget.cacheWidth,
      cacheHeight: widget.cacheHeight,
      keepPreviousImage: widget.keepPreviousImage,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerStateChanged);
    _controller.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeData = SmartImageTheme.maybeOf(context);

    final effectiveShape = widget.shape != SmartImageShape.rectangle
        ? widget.shape
        : (themeData?.shape ?? widget.shape);
    final effectiveRadius = widget.borderRadius ?? themeData?.borderRadius;
    final effectiveFit = widget.fit;
    final effectiveAlignment = widget.alignment;
    final effectiveTransition = widget.transition ??
        themeData?.transition ??
        SmartImageConfig.instance.defaultTransition;
    final effectiveCurve = widget.transitionCurve ??
        themeData?.transitionCurve ??
        Curves.easeOut;

    Widget content = _buildStateWidget(
      context: context,
      themeData: themeData,
      fit: effectiveFit,
      alignment: effectiveAlignment,
      transition: effectiveTransition,
      curve: effectiveCurve,
    );

    // Apply layout bounds
    if (widget.width != null || widget.height != null) {
      content = SizedBox(
        width: widget.width,
        height: widget.height,
        child: content,
      );
    }

    // Apply unified shape clipping
    if (effectiveShape == SmartImageShape.circle) {
      content = ClipOval(child: content);
    } else if (effectiveRadius != null && effectiveRadius != BorderRadius.zero) {
      content = ClipRRect(
        borderRadius: effectiveRadius,
        child: content,
      );
    }

    // Accessibility Semantics
    if (widget.excludeFromSemantics) {
      content = ExcludeSemantics(child: content);
    } else if (widget.semanticLabel != null) {
      content = Semantics(
        label: widget.semanticLabel,
        image: true,
        child: content,
      );
    }

    return content;
  }

  Widget _buildStateWidget({
    required BuildContext context,
    required SmartImageThemeData? themeData,
    required BoxFit fit,
    required Alignment alignment,
    required SmartImageTransition transition,
    required Curve curve,
  }) {
    final state = _controller.state;

    // 1. Success state
    if (state.isSuccess && state.imageInfo != null) {
      final imageWidget = RawImage(
        image: state.imageInfo!.image,
        scale: state.imageInfo!.scale,
        fit: fit,
        alignment: alignment,
        width: widget.width,
        height: widget.height,
      );

      if (transition == SmartImageTransition.none || state.fromMemoryCache) {
        return imageWidget;
      }

      // If we have a previous image or thumbnail, stack them during transition
      final backgroundWidget = _buildBackgroundPlaceholder(context, themeData);

      return Stack(
        fit: StackFit.passthrough,
        children: [
          ?backgroundWidget,
          ImageTransitionBuilder.buildTransition(
            style: transition,
            animation: _animationController,
            curve: curve,
            child: imageWidget,
          ),
        ],
      );
    }

    // 2. Error state
    if (state.isError) {
      return _buildErrorWidget(
        context: context,
        themeData: themeData,
        error: state.error ?? 'Unknown error',
      );
    }

    // 3. Loading / Idle state
    if (widget.keepPreviousImage && _controller.previousImageInfo != null) {
      return RawImage(
        image: _controller.previousImageInfo!.image,
        scale: _controller.previousImageInfo!.scale,
        fit: fit,
        alignment: alignment,
        width: widget.width,
        height: widget.height,
      );
    }

    if (_controller.thumbnailImageInfo != null) {
      return RawImage(
        image: _controller.thumbnailImageInfo!.image,
        scale: _controller.thumbnailImageInfo!.scale,
        fit: fit,
        alignment: alignment,
        width: widget.width,
        height: widget.height,
      );
    }

    return _buildLoadingWidget(
      context: context,
      themeData: themeData,
      progress: state.progress,
    );
  }

  Widget? _buildBackgroundPlaceholder(
    BuildContext context,
    SmartImageThemeData? themeData,
  ) {
    if (_controller.previousImageInfo != null) {
      return RawImage(
        image: _controller.previousImageInfo!.image,
        scale: _controller.previousImageInfo!.scale,
        fit: widget.fit,
        alignment: widget.alignment,
        width: widget.width,
        height: widget.height,
      );
    }
    if (_controller.thumbnailImageInfo != null) {
      return RawImage(
        image: _controller.thumbnailImageInfo!.image,
        scale: _controller.thumbnailImageInfo!.scale,
        fit: widget.fit,
        alignment: widget.alignment,
        width: widget.width,
        height: widget.height,
      );
    }
    return _buildLoadingWidget(context: context, themeData: themeData, progress: null);
  }

  Widget _buildLoadingWidget({
    required BuildContext context,
    required SmartImageThemeData? themeData,
    required SmartImageProgress? progress,
  }) {
    if (widget.loadingBuilder != null) {
      return widget.loadingBuilder!(context, progress);
    }
    if (themeData?.loadingBuilder != null) {
      return themeData!.loadingBuilder!(context, progress);
    }

    if (widget.placeholderBuilder != null) {
      return widget.placeholderBuilder!(context);
    }
    if (themeData?.placeholderBuilder != null) {
      return themeData!.placeholderBuilder!(context);
    }

    if (widget.placeholder != null) {
      return widget.placeholder!;
    }
    if (themeData?.placeholder != null) {
      return themeData!.placeholder!;
    }

    // Default built-in placeholder
    final color = widget.placeholderColor ??
        themeData?.placeholderColor ??
        Colors.grey.withAlpha(50);

    return Container(
      width: widget.width,
      height: widget.height,
      color: color,
      alignment: Alignment.center,
      child: progress != null && progress.progress != null
          ? SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                value: progress.progress,
                strokeWidth: 2.5,
              ),
            )
          : const ShimmerPlaceholder(),
    );
  }

  Widget _buildErrorWidget({
    required BuildContext context,
    required SmartImageThemeData? themeData,
    required Object error,
  }) {
    if (widget.errorBuilder != null) {
      return widget.errorBuilder!(context, error, _controller.retry);
    }
    if (themeData?.errorBuilder != null) {
      return themeData!.errorBuilder!(context, error, _controller.retry);
    }
    if (widget.errorWidget != null) {
      return widget.errorWidget!;
    }
    if (themeData?.errorWidget != null) {
      return themeData!.errorWidget!;
    }

    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.grey.withAlpha(40),
      padding: const EdgeInsets.all(8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.broken_image_outlined,
              color: Colors.grey,
              size: 28,
            ),
            const SizedBox(height: 4),
            const Text(
              'Failed to load',
              style: TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: _controller.retry,
              borderRadius: BorderRadius.circular(4),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blueAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
