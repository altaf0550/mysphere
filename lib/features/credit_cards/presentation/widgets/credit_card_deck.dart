import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/features/credit_cards/domain/credit_card_stack.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_plastic.dart';

/// Wallet deck. The front face is the full plastic; two cards at most peek
/// behind it. A horizontal swipe, or a tap on a peek, brings another card
/// forward. Every view is included, including siblings that share a limit.
class CreditCardDeck extends StatefulWidget {
  const CreditCardDeck({super.key, required this.views, required this.money});

  final List<CreditCardView> views;
  final CurrencyFormatter money;

  @override
  State<CreditCardDeck> createState() => _CreditCardDeckState();
}

class _CreditCardDeckState extends State<CreditCardDeck>
    with SingleTickerProviderStateMixin {
  var _front = 0;
  var _shift = 0.0;
  var _generation = 0;
  VoidCallback? _tick;
  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: AppMotion.normal);
  }

  @override
  void didUpdateWidget(CreditCardDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    final length = widget.views.length;
    if (length == 0) {
      _front = 0;
      _shift = 0;
      return;
    }
    if (_front >= length) _front = length - 1;
  }

  @override
  void dispose() {
    _clearTick();
    _motion.dispose();
    super.dispose();
  }

  void _clearTick() {
    final tick = _tick;
    if (tick == null) return;
    _motion.removeListener(tick);
    _tick = null;
  }

  Future<bool> _animateTo(double target, int indexDelta) async {
    final gen = ++_generation;
    final from = _shift;
    void tick() {
      if (!mounted || gen != _generation) return;
      final t = AppMotion.standard.transform(_motion.value);
      setState(() => _shift = from + (target - from) * t);
    }

    _clearTick();
    _tick = tick;
    _motion
      ..stop()
      ..reset();
    _motion.addListener(tick);
    try {
      await _motion.forward();
    } finally {
      if (mounted && _tick == tick) _clearTick();
    }
    if (!mounted || gen != _generation) return false;
    setState(() {
      final length = widget.views.length;
      if (indexDelta != 0 && length > 0) {
        _front = creditCardStackIndex(_front, indexDelta, length);
      }
      _shift = 0;
    });
    return true;
  }

  Future<void> _advance(int steps) async {
    for (var i = 0; i < steps; i++) {
      final completed = await _animateTo(-1, 1);
      if (!mounted || !completed) return;
    }
  }

  void _bringForward(int steps) {
    if (steps <= 0 || _motion.isAnimating || widget.views.length < 2) return;
    HapticFeedback.selectionClick();
    _advance(steps);
  }

  void _onDragStart(DragStartDetails details) {
    _generation++;
    _clearTick();
    _motion.stop();
  }

  void _onDragUpdate(DragUpdateDetails details, double width) {
    if (width <= 0) return;
    setState(() {
      _shift = (_shift + details.delta.dx / width).clamp(-1.0, 1.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final length = widget.views.length;
    if (length < 2) {
      _animateTo(0, 0);
      return;
    }
    final velocity = details.primaryVelocity ?? 0;
    if (velocity <= -700 || (_shift <= -0.22 && velocity < 200)) {
      HapticFeedback.selectionClick();
      _animateTo(-1, 1);
      return;
    }
    if (velocity >= 700 || (_shift >= 0.22 && velocity > -200)) {
      HapticFeedback.selectionClick();
      _animateTo(1, -1);
      return;
    }
    _animateTo(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    final views = widget.views;
    final length = views.length;
    if (length == 0) return const SizedBox.shrink();

    final behind = creditCardStackBehindCount(length);
    final poses = creditCardStackPoses(
      front: _front,
      shift: _shift,
      length: length,
    );
    final ordered = poses.entries.toList()
      ..sort((a, b) {
        final aOnTop =
            a.value.fly != 0 || a.value.role == CardStackRole.leaving;
        final bOnTop =
            b.value.fly != 0 || b.value.role == CardStackRole.leaving;
        if (aOnTop != bOnTop) return aOnTop ? 1 : -1;
        return b.value.depth.compareTo(a.value.depth);
      });
    final idle = _shift.abs() < 0.001 && !_motion.isAnimating;
    final shown = _shift <= -0.5
        ? creditCardStackIndex(_front, 1, length)
        : _shift >= 0.5
        ? creditCardStackIndex(_front, -1, length)
        : _front;

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final cardHeight = width / AppSize.cardAspectRatio;
            final deckHeight =
                cardHeight + AppSpacing.xl * behind + AppSpacing.xxl;

            return SizedBox(
              height: deckHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final entry in ordered)
                    _placedCard(
                      context: context,
                      index: entry.key,
                      pose: entry.value,
                      view: views[entry.key],
                      width: width,
                      idle: idle,
                      length: length,
                    ),
                ],
              ),
            );
          },
        ),
        if (length > 1) ...[
          AppGap.sm,
          Text(
            '${shown + 1} / $length',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }

  Widget _placedCard({
    required BuildContext context,
    required int index,
    required CardStackPose pose,
    required CreditCardView view,
    required double width,
    required bool idle,
    required int length,
  }) {
    final top = pose.depth * AppSpacing.xl;
    final inset = pose.depth * AppSpacing.xs;
    final dx = pose.fly * width;
    final openDetail =
        idle && pose.role == CardStackRole.front && index == _front;
    // Continuous from the first pixel of a swipe. A threshold that mounts a
    // ColorFilter (or an Opacity around the blur) drops the halo for a frame.
    final dim = (0.14 * pose.depth).clamp(0.0, 0.28);
    final fade = pose.opacity.clamp(0.0, 1.0);

    Widget face = CreditCardPlastic(
      view: view,
      money: widget.money,
      // Stats (including the utilization reminder) stay on the front face.
      // Peeking cards are the plastic only, so the offset edge stays clean.
      showStats: pose.depth < 0.5,
      elevated: false,
      heroTag: openDetail ? creditCardHeroTag(view.card.uuid) : null,
      onTap: openDetail
          ? () => context.push('/credit-cards/${view.card.uuid}')
          : null,
    );

    face = Opacity(
      opacity: fade,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          face,
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brXxl,
                  color: Colors.black.withValues(alpha: dim),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (index == _front && length > 1) {
      face = GestureDetector(
        onHorizontalDragStart: _onDragStart,
        onHorizontalDragUpdate: (details) => _onDragUpdate(details, width),
        onHorizontalDragEnd: _onDragEnd,
        child: face,
      );
    } else if (pose.role == CardStackRole.behind && idle) {
      final steps = pose.depth.round().clamp(1, 2);
      face = Semantics(
        button: true,
        label: 'Bring ${view.card.faceName} forward',
        child: GestureDetector(
          onTap: () => _bringForward(steps),
          child: ExcludeSemantics(child: face),
        ),
      );
    } else if (!openDetail) {
      face = IgnorePointer(child: face);
    }

    return Positioned(
      key: ValueKey(index),
      top: top,
      left: inset + dx,
      right: inset - dx,
      // Rotation stays in the tree at rest (angle 0) so the swipe does not
      // mount a new transform and discard the halo layer.
      child: Transform.rotate(
        angle: pose.fly * 0.05,
        alignment: Alignment.bottomCenter,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            IgnorePointer(
              child: AspectRatio(
                aspectRatio: AppSize.cardAspectRatio,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.brXxl,
                    // Fade the blur by its own alpha. An Opacity or
                    // ColorFilter over this shadow flickers while shift moves.
                    boxShadow: creditCardFaceShadows(
                      creditCardShadowColor(view.card),
                      strength: fade * (1 - dim),
                    ),
                  ),
                ),
              ),
            ),
            face,
          ],
        ),
      ),
    );
  }
}
