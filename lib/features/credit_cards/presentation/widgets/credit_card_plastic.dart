import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/brand/brand_logo.dart';
import 'package:mysphere/core/brand/card_art.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/brand/card_face_motif.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';

/// Hero tag for the card with this id, so the list and the detail screen agree.
String creditCardHeroTag(String cardUuid) => 'credit-card-$cardUuid';

/// A real-plastic credit card: ID-1 proportions, bank-coloured texture, chip,
/// number, name and network mark. App numbers (outstanding, due) sit in a
/// docked strip under the face — they are not printed on the plastic.
class CreditCardPlastic extends StatelessWidget {
  const CreditCardPlastic({
    super.key,
    required this.view,
    required this.money,
    this.onTap,
    this.heroTag,
    this.showStats = true,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final VoidCallback? onTap;
  final String? heroTag;

  /// Detail already spells the figures out below, so it turns the strip off.
  final bool showStats;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final brand = resolveBankBrand(card.bankName);
    final palette = _CardPalette.resolve(brand: brand, colorHex: card.colorHex);

    Widget face = _PlasticFace(
      view: view,
      brand: brand,
      palette: palette,
      elevated: !showStats,
      docked: showStats,
    );

    if (heroTag != null) {
      face = Hero(
        tag: heroTag!,
        flightShuttleBuilder: (_, _, _, _, toHeroContext) =>
            toHeroContext.widget,
        child: face,
      );
    }

    final content = showStats
        ? _WalletCard(
            face: face,
            panel: _StatsStrip(view: view, money: money),
            shadowColor: palette.shadowColor,
          )
        : face;

    return _PressableCard(
      onTap: onTap,
      semanticLabel: _semanticLabel(card, brand),
      child: content,
    );
  }

  String _semanticLabel(CreditCard card, BankBrand brand) {
    final network = networkBrandFor(card.network).label;
    return '${card.displayName}, $network card from ${brand.name}, '
        'outstanding ${money.format(view.cardOutstanding)}, '
        'available ${money.format(view.available)}';
  }
}

class _CardPalette {
  const _CardPalette({
    required this.deep,
    required this.mid,
    required this.glow,
    required this.accent,
    required this.ink,
    required this.shadowColor,
    required this.onCard,
    required this.onCardMuted,
  });

  final Color deep;
  final Color mid;
  final Color glow;
  final Color accent;
  final Color ink;
  final Color shadowColor;
  final Color onCard;
  final Color onCardMuted;

  static _CardPalette resolve({
    required BankBrand brand,
    required int? colorHex,
  }) {
    final base = colorHex != null ? Color(colorHex) : brand.primary;
    final second = colorHex != null
        ? Color.lerp(base, Colors.black, 0.42)!
        : brand.secondary;
    final deep = Color.lerp(second, const Color(0xFF07090D), 0.42)!;
    final mid = Color.lerp(base, deep, 0.28)!;
    final glow = Color.lerp(base, Colors.white, 0.18)!;
    final accent = Color.lerp(base, const Color(0xFFD4A574), 0.22)!;

    return _CardPalette(
      deep: deep,
      mid: mid,
      glow: glow,
      accent: accent,
      ink: Colors.white.withValues(alpha: 0.16),
      shadowColor: base,
      onCard: Colors.white,
      onCardMuted: Colors.white.withValues(alpha: 0.72),
    );
  }
}

class _PressableCard extends StatefulWidget {
  const _PressableCard({required this.child, this.onTap, this.semanticLabel});

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      button: widget.onTap != null,
      container: true,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? 0.975 : 1.0,
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          child: ExcludeSemantics(child: widget.child),
        ),
      ),
    );
  }
}

/// The ID-1 face. Layout is a [Stack] of [Positioned] slots so it cannot
/// overflow the way a Column of stats used to, at any text scale.
class _PlasticFace extends StatelessWidget {
  const _PlasticFace({
    required this.view,
    required this.brand,
    required this.palette,
    required this.elevated,
    required this.docked,
  });

  final CreditCardView view;
  final BankBrand brand;
  final _CardPalette palette;
  final bool elevated;

  /// Square where the stats strip meets the face, rounded everywhere else.
  final bool docked;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final motif = motifForBrand(brand);
    final radius = docked
        ? const BorderRadius.vertical(top: Radius.circular(AppRadius.xxl))
        : AppRadius.brXxl;

    return AspectRatio(
      aspectRatio: AppSize.cardAspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: elevated
              ? [
                  BoxShadow(
                    color: palette.shadowColor.withValues(alpha: 0.18),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                  BoxShadow(
                    color: palette.shadowColor.withValues(alpha: 0.32),
                    blurRadius: 22,
                    offset: const Offset(0, 14),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;
              final pad = w * 0.05;
              final due = card.nextDueDate();
              final dueLabel =
                  '${due.month.toString().padLeft(2, '0')}/${(due.year % 100).toString().padLeft(2, '0')}';
              final logoH = (h * 0.125).clamp(20.0, 24.0);

              return Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.55, -0.05),
                          radius: 1.15,
                          colors: [palette.glow, palette.mid, palette.deep],
                          stops: const [0.0, 0.42, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: CardFaceMotifPainter(
                        motif: motif,
                        ink: palette.ink,
                        accent: palette.accent,
                      ),
                    ),
                  ),
                  const Positioned.fill(child: CardSheen(opacity: 0.82)),
                  // A dark lip on the far edge so the face reads as a slab of
                  // plastic, not a flat fill.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: h * 0.045,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x59000000)],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0.02),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: h * 0.07,
                    left: pad,
                    child: BankLogoPlate(
                      brand: brand,
                      height: logoH,
                      maxWidth: w * 0.32,
                    ),
                  ),
                  if ((card.nickname ?? '').trim().isNotEmpty)
                    Positioned(
                      top: h * 0.08,
                      right: pad,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: w * 0.48),
                        child: Text(
                          card.nickname!.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: palette.onCard,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: pad,
                    top: h * 0.32,
                    child: EmvChip(width: w * 0.092),
                  ),
                  Positioned(
                    left: pad + w * 0.115,
                    top: h * 0.335,
                    child: ContactlessGlyph(
                      size: h * 0.095,
                      color: palette.onCard.withValues(alpha: 0.8),
                    ),
                  ),
                  Positioned(
                    left: pad,
                    right: pad,
                    top: h * 0.52,
                    child: _EmbossedNumber(
                      value: card.maskedNumber,
                      color: palette.onCard,
                    ),
                  ),
                  Positioned(
                    left: pad,
                    bottom: h * 0.07,
                    right: w * 0.26,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'VALID THRU  $dueLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: palette.onCardMuted,
                                letterSpacing: 0.7,
                                fontSize: (h * 0.052).clamp(8.0, 10.0),
                                height: 1.1,
                              ),
                        ),
                        SizedBox(height: h * 0.01),
                        Text(
                          ((card.nickname ?? '').trim().isNotEmpty
                                  ? brand.name
                                  : card.faceName)
                              .toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: palette.onCard,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w600,
                                height: 1.1,
                                fontSize: (h * 0.07).clamp(10.0, 13.0),
                              ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: pad,
                    bottom: h * 0.065,
                    child: NetworkLogo(
                      network: card.network,
                      onDark: true,
                      scale: (h / 230).clamp(0.78, 1.0),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EmbossedNumber extends StatelessWidget {
  const _EmbossedNumber({required this.value, required this.color});

  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        value,
        maxLines: 1,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.2,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
          shadows: const [
            Shadow(
              color: Color(0x66000000),
              offset: Offset(0, 1.2),
              blurRadius: 0.4,
            ),
            Shadow(
              color: Color(0x33FFFFFF),
              offset: Offset(0, -0.6),
              blurRadius: 0.3,
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.face,
    required this.panel,
    required this.shadowColor,
  });

  final Widget face;
  final Widget panel;
  final Color shadowColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.brXxl,
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.brXxl,
        child: ColoredBox(
          color: context.surfaceElevatedColor,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [face, panel],
          ),
        ),
      ),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.view, required this.money});

  final CreditCardView view;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final util = view.utilization;
    final percent = (util * 100).round();
    final meterColor = utilizationColor(util, context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      view.isShared ? 'This card' : 'Outstanding',
                      style: theme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        money.formatTrim(view.cardOutstanding),
                        style: theme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppGap.hSm,
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$percent% used',
                    style: theme.labelSmall?.copyWith(color: meterColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${money.formatTrim(view.available)} left',
                    style: theme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppMeter(
            value: util,
            color: meterColor,
            trackColor: context.borderColor,
            height: 6,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(
                Icons.event_outlined,
                size: 14,
                color: view.card.isDueSoon
                    ? context.warningColor
                    : context.textSecondary,
              ),
              AppGap.hXxs,
              Expanded(
                child: Text(
                  '${money.formatTrim(view.card.statementDueAmount)} due '
                  '${AppDateUtils.dayMonth(view.card.nextDueDate())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.bodySmall?.copyWith(
                    color: view.card.isDueSoon
                        ? context.warningColor
                        : context.textSecondary,
                    fontWeight: view.card.isDueSoon
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              if (view.isShared)
                Text(
                  '${view.siblingCount} cards pooled',
                  style: theme.labelSmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A rounded progress meter that animates to its value, so a card scrolling
/// into view fills rather than snapping.
class AppMeter extends StatelessWidget {
  const AppMeter({
    super.key,
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 5,
  });

  final double value;
  final Color color;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.brPill,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: AppMotion.deliberate,
        curve: AppMotion.meter,
        builder: (context, animated, _) => SizedBox(
          height: height,
          child: LinearProgressIndicator(
            value: animated,
            minHeight: height,
            backgroundColor: trackColor,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Utilisation colour. Amber past 70%, red past 90% — the thresholds banks
/// use when they warn about credit-score impact.
Color utilizationColor(double utilization, [BuildContext? context]) {
  if (utilization >= 0.9) {
    return context?.outflowColor ?? const Color(0xFFF87171);
  }
  if (utilization >= 0.7) {
    return context?.warningColor ?? const Color(0xFFFBBF24);
  }
  if (context != null) return context.inflowColor;
  return const Color(0xFF34D399);
}

Color creditActivityColor(BuildContext context, CreditCardActivityType type) {
  return switch (type) {
    CreditCardActivityType.payment => context.inflowColor,
    CreditCardActivityType.purchase => context.outflowColor,
    CreditCardActivityType.cashDraw => context.warningColor,
    CreditCardActivityType.charge => context.outflowColor,
    CreditCardActivityType.adjustment => context.textSecondary,
  };
}

IconData creditActivityIcon(CreditCardActivityType type) {
  return switch (type) {
    CreditCardActivityType.payment => Icons.south_west_rounded,
    CreditCardActivityType.purchase => Icons.shopping_bag_outlined,
    CreditCardActivityType.cashDraw => Icons.currency_exchange_rounded,
    CreditCardActivityType.charge => Icons.receipt_long_outlined,
    CreditCardActivityType.adjustment => Icons.tune_rounded,
  };
}
