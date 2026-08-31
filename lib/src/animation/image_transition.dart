import 'package:flutter/widgets.dart';
import '../models/smart_image_transition.dart';

/// Helper to render image transition animations.
class ImageTransitionBuilder {
  ImageTransitionBuilder._();

  /// Builds a transition widget for the given [style], [animation], and [child].
  static Widget buildTransition({
    required SmartImageTransition style,
    required Animation<double> animation,
    required Curve curve,
    required Widget child,
  }) {
    final curvedAnimation = CurvedAnimation(parent: animation, curve: curve);

    switch (style) {
      case SmartImageTransition.fade:
        return FadeTransition(
          opacity: curvedAnimation,
          child: child,
        );

      case SmartImageTransition.scale:
        return ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curvedAnimation),
          child: child,
        );

      case SmartImageTransition.fadeScale:
        return FadeTransition(
          opacity: curvedAnimation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(curvedAnimation),
            child: child,
          ),
        );

      case SmartImageTransition.none:
        return child;
    }
  }
}
