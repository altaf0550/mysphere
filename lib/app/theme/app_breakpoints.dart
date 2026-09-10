import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_spacing.dart';

/// Width classes, following Material 3's window size classes.
///
/// The app was built for one phone width, so on a tablet or a large foldable
/// every list row stretched to the full width and the text lines got too long
/// to track. These give screens a way to adapt without each one inventing its
/// own pixel thresholds.
enum AppWindowClass {
  /// Phones in portrait, under 600. The design baseline.
  compact,

  /// Large foldables and tablets in portrait, 600–839.
  medium,

  /// Tablets in landscape and desktop, 840 and up.
  expanded,
}

class AppBreakpoints {
  AppBreakpoints._();

  static const medium = 600.0;
  static const expanded = 840.0;

  /// Widest a single column of content is allowed to get.
  ///
  /// Past roughly this, a line of text is long enough that the eye loses the
  /// start of the next line, and a list row's leading icon and trailing value
  /// end up too far apart to read as one row.
  static const contentMaxWidth = 640.0;

  /// Upper bound on the OS text-size setting.
  ///
  /// The app honours the user's text size, but several components have fixed
  /// heights (fields, chips, the nav bar), so unbounded scaling clips them.
  /// This is the largest factor everything still fits at.
  static const maxTextScale = 1.4;

  static AppWindowClass classify(double width) {
    if (width >= expanded) return AppWindowClass.expanded;
    if (width >= medium) return AppWindowClass.medium;
    return AppWindowClass.compact;
  }

  /// Screen gutter for the given width. Wider screens get more breathing room
  /// so content is not pinned to the bezel.
  static double gutterFor(AppWindowClass windowClass) {
    return switch (windowClass) {
      AppWindowClass.compact => AppSpacing.md,
      AppWindowClass.medium => AppSpacing.xl,
      AppWindowClass.expanded => AppSpacing.xxl,
    };
  }

  /// How many columns a grid of cards should use.
  static int gridColumnsFor(AppWindowClass windowClass) {
    return switch (windowClass) {
      AppWindowClass.compact => 2,
      AppWindowClass.medium => 3,
      AppWindowClass.expanded => 4,
    };
  }
}

extension AppBreakpointsX on BuildContext {
  AppWindowClass get windowClass =>
      AppBreakpoints.classify(MediaQuery.sizeOf(this).width);

  bool get isCompactWidth => windowClass == AppWindowClass.compact;

  /// True on tablets and large foldables, where a phone-width layout would
  /// stretch rather than scale.
  bool get isWideWidth => windowClass != AppWindowClass.compact;

  double get screenGutter => AppBreakpoints.gutterFor(windowClass);

  int get gridColumns => AppBreakpoints.gridColumnsFor(windowClass);
}

/// Centres and caps the width of a screen's content.
///
/// A no-op at phone widths, so wrapping a screen in it costs nothing on the
/// devices most people use.
class AppPageWidth extends StatelessWidget {
  const AppPageWidth({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width <= maxWidth) return child;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
