import 'package:flutter/widgets.dart';
import '../models/smart_image_progress.dart';
import '../models/smart_image_shape.dart';
import '../models/smart_image_transition.dart';

/// Defines visual and behavioral defaults for [SmartImage] widgets within a subtree.
@immutable
class SmartImageThemeData {
  final Duration? transitionDuration;
  final Curve? transitionCurve;
  final SmartImageTransition? transition;
  final BorderRadius? borderRadius;
  final SmartImageShape? shape;
  final BoxFit? fit;
  final Alignment? alignment;
  final Color? placeholderColor;
  final Widget? placeholder;
  final Widget Function(BuildContext context)? placeholderBuilder;
  final Widget Function(BuildContext context, SmartImageProgress? progress)?
      loadingBuilder;
  final Widget? errorWidget;
  final Widget Function(
    BuildContext context,
    Object error,
    VoidCallback retry,
  )? errorBuilder;

  const SmartImageThemeData({
    this.transitionDuration,
    this.transitionCurve,
    this.transition,
    this.borderRadius,
    this.shape,
    this.fit,
    this.alignment,
    this.placeholderColor,
    this.placeholder,
    this.placeholderBuilder,
    this.loadingBuilder,
    this.errorWidget,
    this.errorBuilder,
  });

  SmartImageThemeData copyWith({
    Duration? transitionDuration,
    Curve? transitionCurve,
    SmartImageTransition? transition,
    BorderRadius? borderRadius,
    SmartImageShape? shape,
    BoxFit? fit,
    Alignment? alignment,
    Color? placeholderColor,
    Widget? placeholder,
    Widget Function(BuildContext context)? placeholderBuilder,
    Widget Function(BuildContext context, SmartImageProgress? progress)?
        loadingBuilder,
    Widget? errorWidget,
    Widget Function(
      BuildContext context,
      Object error,
      VoidCallback retry,
    )? errorBuilder,
  }) {
    return SmartImageThemeData(
      transitionDuration: transitionDuration ?? this.transitionDuration,
      transitionCurve: transitionCurve ?? this.transitionCurve,
      transition: transition ?? this.transition,
      borderRadius: borderRadius ?? this.borderRadius,
      shape: shape ?? this.shape,
      fit: fit ?? this.fit,
      alignment: alignment ?? this.alignment,
      placeholderColor: placeholderColor ?? this.placeholderColor,
      placeholder: placeholder ?? this.placeholder,
      placeholderBuilder: placeholderBuilder ?? this.placeholderBuilder,
      loadingBuilder: loadingBuilder ?? this.loadingBuilder,
      errorWidget: errorWidget ?? this.errorWidget,
      errorBuilder: errorBuilder ?? this.errorBuilder,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SmartImageThemeData &&
          runtimeType == other.runtimeType &&
          transitionDuration == other.transitionDuration &&
          transitionCurve == other.transitionCurve &&
          transition == other.transition &&
          borderRadius == other.borderRadius &&
          shape == other.shape &&
          fit == other.fit &&
          alignment == other.alignment &&
          placeholderColor == other.placeholderColor &&
          placeholder == other.placeholder &&
          errorWidget == other.errorWidget;

  @override
  int get hashCode => Object.hash(
        transitionDuration,
        transitionCurve,
        transition,
        borderRadius,
        shape,
        fit,
        alignment,
        placeholderColor,
        placeholder,
        errorWidget,
      );
}

/// An [InheritedWidget] that provides [SmartImageThemeData] down the widget tree.
class SmartImageTheme extends InheritedTheme {
  final SmartImageThemeData data;

  const SmartImageTheme({
    super.key,
    required this.data,
    required super.child,
  });

  /// Retrieves the closest [SmartImageThemeData] or null if not found.
  static SmartImageThemeData? maybeOf(BuildContext context) {
    final theme =
        context.dependOnInheritedWidgetOfExactType<SmartImageTheme>();
    return theme?.data;
  }

  /// Retrieves the closest [SmartImageThemeData] or a default instance.
  static SmartImageThemeData of(BuildContext context) {
    return maybeOf(context) ?? const SmartImageThemeData();
  }

  @override
  bool updateShouldNotify(SmartImageTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) {
    return SmartImageTheme(data: data, child: child);
  }
}
