/// The transition animation style between placeholder and loaded image.
enum SmartImageTransition {
  /// Smooth cross-fade animation.
  fade,

  /// Scale animation from smaller to full size.
  scale,

  /// Simultaneous fade and subtle scale animation.
  fadeScale,

  /// Instantly switch without animation.
  none,
}
