import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';

/// Staggered entrance for list content.
///
/// Screens were each calling `.animate(delay: (i * 40).ms).fadeIn(...)` with
/// their own delays and durations, so lists entered at visibly different
/// speeds. This is the one definition; timings come from [AppMotion].
class AppStagger {
  AppStagger._();

  /// Wrap each child so it fades and lifts in, offset by its position.
  ///
  /// The delay is capped by [AppMotion.staggerFor], so a long list does not
  /// leave the last rows waiting seconds to appear.
  ///
  /// Pass [spacing] to have the gap between items travel with them; laying the
  /// gaps out separately leaves fixed holes where the not-yet-arrived items
  /// will be.
  static List<Widget> children(
    Iterable<Widget> children, {
    int startIndex = 0,
    double spacing = 0,
  }) {
    final items = children.toList();
    return [
      for (final (index, child) in items.indexed)
        AppStaggerItem(
          index: startIndex + index,
          child: spacing == 0 || index == items.length - 1
              ? child
              : Padding(
                  padding: EdgeInsets.only(bottom: spacing),
                  child: child,
                ),
        ),
    ];
  }

  /// `itemBuilder` wrapper for `ListView.builder` and friends.
  static Widget item({required int index, required Widget child}) =>
      AppStaggerItem(index: index, child: child);
}

/// A single staggered entrance. Animates once on mount and then gets out of
/// the way, so scrolling never re-triggers it.
class AppStaggerItem extends StatefulWidget {
  const AppStaggerItem({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<AppStaggerItem> createState() => _AppStaggerItemState();
}

class _AppStaggerItemState extends State<AppStaggerItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.enter,
  );

  @override
  void initState() {
    super.initState();
    final delay = AppMotion.staggerFor(widget.index);
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fade,
      child: widget.child,
      builder: (context, child) {
        return Opacity(
          opacity: _fade.value,
          child: Transform.translate(
            // A short lift reads as "arriving" without shifting layout enough
            // to look unstable.
            offset: Offset(0, 12 * (1 - _fade.value)),
            child: child,
          ),
        );
      },
    );
  }
}
