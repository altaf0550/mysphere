import 'package:flutter/animation.dart';

/// Motion spec. Durations and curves live here so animations read the same
/// everywhere instead of each file inventing its own timing.
class AppMotion {
  AppMotion._();

  /// 100ms — press feedback, ripple-adjacent state flips.
  static const instant = Duration(milliseconds: 100);

  /// 150ms — hover/selection colour changes, small icon swaps.
  static const fast = Duration(milliseconds: 150);

  /// 250ms — the default. Expand/collapse, cross-fades, chip selection.
  static const normal = Duration(milliseconds: 250);

  /// 350ms — page transitions, bottom sheets.
  static const slow = Duration(milliseconds: 350);

  /// 500ms — hero transitions and first-paint reveals.
  static const deliberate = Duration(milliseconds: 500);

  /// Per-item delay in a staggered list entrance.
  static const stagger = Duration(milliseconds: 40);

  /// Cap on stagger delay, so item 40 does not wait 1.6 seconds.
  static const maxStaggerIndex = 8;

  /// Material 3 "emphasized decelerate" — things entering the screen.
  static const enter = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Material 3 "emphasized accelerate" — things leaving the screen.
  static const exit = Cubic(0.3, 0.0, 0.8, 0.15);

  /// Standard easing for state changes that stay on screen.
  static const standard = Curves.easeOutCubic;

  /// For things that should feel physical: FABs, sheets, card presses.
  static const spring = Curves.easeOutBack;

  /// Progress bars and meters filling up.
  static const meter = Curves.easeOutCubic;

  /// Stagger delay for the item at [index], clamped so long lists stay snappy.
  static Duration staggerFor(int index) {
    final capped = index > maxStaggerIndex ? maxStaggerIndex : index;
    return stagger * capped;
  }
}
