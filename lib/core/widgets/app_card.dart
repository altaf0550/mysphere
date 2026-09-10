import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';

/// How much a card lifts off the background.
enum AppCardElevation {
  /// Bordered, no shadow. For cards inside another card or a dense list.
  flat,

  /// The default: border plus a soft shadow.
  raised,
}

/// The app's surface container.
///
/// Every panel, tile and grouped section goes through this so radius, border,
/// shadow and padding stay identical across screens.
class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.onTap,
    this.onLongPress,
    this.radius = AppRadius.lg,
    this.color,
    this.borderColor,
    this.gradient,
    this.elevation = AppCardElevation.raised,
    this.accentEdge,
    this.semanticLabel,
    this.clipBehavior = Clip.antiAlias,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double radius;
  final Color? color;
  final Color? borderColor;

  /// Replaces the flat fill. Used by hero/summary cards.
  final Gradient? gradient;

  final AppCardElevation elevation;

  /// A coloured bar down the leading edge, for categorising a card at a glance.
  final Color? accentEdge;

  final String? semanticLabel;
  final Clip clipBehavior;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  var _pressed = false;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (!_interactive || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(widget.radius);
    final fill = widget.color ?? context.surfaceColor;

    Widget content = Padding(padding: widget.padding, child: widget.child);

    if (widget.accentEdge != null) {
      content = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: widget.accentEdge),
            Expanded(child: content),
          ],
        ),
      );
    }

    // ListTile paints ink on the nearest Material. Without one here, the
    // coloured DecoratedBox below hides splashes and Flutter asserts.
    content = Material(
      type: MaterialType.transparency,
      child: _interactive
          ? InkWell(
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              borderRadius: borderRadius,
              child: content,
            )
          : content,
    );

    Widget card = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      decoration: BoxDecoration(
        color: widget.gradient == null ? fill : null,
        gradient: widget.gradient,
        borderRadius: borderRadius,
        border: Border.all(color: widget.borderColor ?? context.borderColor),
        boxShadow: widget.elevation == AppCardElevation.raised && !_pressed
            ? [context.softShadow]
            : null,
      ),
      clipBehavior: widget.clipBehavior,
      child: content,
    );

    if (_interactive) {
      card = GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1.0,
          duration: AppMotion.instant,
          curve: AppMotion.standard,
          child: card,
        ),
      );
    }

    if (widget.semanticLabel != null) {
      card = Semantics(
        label: widget.semanticLabel,
        button: _interactive,
        container: true,
        child: card,
      );
    }

    return card;
  }
}
