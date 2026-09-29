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
import 'package:mysphere/features/credit_cards/domain/credit_utilization.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';

/// Hero tag for the card with this id, so the list and the detail screen agree.
String creditCardHeroTag(String cardUuid) => 'credit-card-$cardUuid';

/// A real-plastic credit card. Outstanding, utilisation and the bill sit on
/// the face so the wallet is one object, not a card taped to a stats sheet.
class CreditCardPlastic extends StatelessWidget {
  const CreditCardPlastic({
    super.key,
    required this.view,
    required this.money,
    this.onTap,
    this.heroTag,
    this.showStats = true,
    this.elevated = true,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final VoidCallback? onTap;
  final String? heroTag;

  /// List paints figures on the plastic. Detail turns this off because the
  /// same numbers are spelled out under the face.
  final bool showStats;

  /// Deck paints its own halo outside the swipe layers. List and detail keep
  /// the shadow on the plastic.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final brand = resolveBankBrand(card.bankName);
    final palette = _CardPalette.resolve(brand: brand, colorHex: card.colorHex);

    Widget face = _PlasticFace(
      view: view,
      brand: brand,
      palette: palette,
      elevated: elevated,
      reserveFooter: showStats,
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
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              face,
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.15),
                      ),
                      child: _OnCardDetails(
                        view: view,
                        money: money,
                        onCard: palette.onCard,
                        onCardMuted: palette.onCardMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
    final due = switch (card.billState) {
      CreditCardBillState.due =>
        '${money.format(card.statementDueAmount)} due ${AppDateUtils.dayMonth(card.billDueDate())}',
      CreditCardBillState.paid => 'bill paid',
      CreditCardBillState.none => 'no bill due',
    };
    final reminder = creditUtilizationReminder(
      utilization: view.utilization,
      effectiveLimit: view.effectiveLimit,
    );
    final usage = reminder == null ? '' : ', $reminder';
    return '${card.displayName}, $network card from ${brand.name}, '
        'outstanding ${money.format(view.cardOutstanding)}, '
        '$due, available ${money.format(view.available)}$usage';
  }
}

/// Base colour of the plastic's drop shadow (the card colour, else the brand).
Color creditCardShadowColor(CreditCard card) {
  if (card.colorHex != null) return Color(card.colorHex!);
  return resolveBankBrand(card.bankName).primary;
}

/// Halo under the plastic. [strength] scales both alphas so a deck can fade
/// the blur by recoloring it. Wrapping the same blur in [Opacity] or a
/// [ColorFilter] re-rasterizes the mask every frame and the halo flickers.
List<BoxShadow> creditCardFaceShadows(
  Color shadowColor, {
  double strength = 1,
}) {
  final t = strength.clamp(0.0, 1.0);
  return [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.18 * t),
      blurRadius: 8,
      offset: const Offset(0, 3),
    ),
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.32 * t),
      blurRadius: 22,
      offset: const Offset(0, 14),
    ),
  ];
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
    required this.reserveFooter,
  });

  final CreditCardView view;
  final BankBrand brand;
  final _CardPalette palette;
  final bool elevated;

  /// Leave the bottom of the face clear so outstanding / due can sit on it.
  final bool reserveFooter;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final motif = motifForBrand(brand);
    final radius = AppRadius.brXxl;

    return AspectRatio(
      aspectRatio: AppSize.cardAspectRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: elevated
              ? creditCardFaceShadows(palette.shadowColor)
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
              final chipTop = reserveFooter ? h * 0.22 : h * 0.32;
              final numberTop = reserveFooter ? h * 0.40 : h * 0.52;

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
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: reserveFooter ? h * 0.52 : h * 0.045,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0x00000000),
                            Color(reserveFooter ? 0xB3000000 : 0x59000000),
                          ],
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
                    top: chipTop,
                    child: EmvChip(width: w * 0.092),
                  ),
                  Positioned(
                    left: pad + w * 0.115,
                    top: chipTop + h * 0.015,
                    child: ContactlessGlyph(
                      size: h * 0.095,
                      color: palette.onCard.withValues(alpha: 0.8),
                    ),
                  ),
                  Positioned(
                    left: pad,
                    right: reserveFooter ? w * 0.26 : pad,
                    top: numberTop,
                    child: _EmbossedNumber(
                      value: card.maskedNumber,
                      color: palette.onCard,
                    ),
                  ),
                  if (!reserveFooter) ...[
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
                  ] else
                    Positioned(
                      right: pad,
                      top: numberTop - 2,
                      child: NetworkLogo(
                        network: card.network,
                        onDark: true,
                        scale: (h / 250).clamp(0.7, 0.92),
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

/// Outstanding, utilisation and the bill, printed on the plastic rather than
/// taped underneath it.
class _OnCardDetails extends StatelessWidget {
  const _OnCardDetails({
    required this.view,
    required this.money,
    required this.onCard,
    required this.onCardMuted,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final Color onCard;
  final Color onCardMuted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final util = view.utilization;
    final reminder = creditUtilizationReminder(
      utilization: util,
      effectiveLimit: view.effectiveLimit,
    );
    final meterColor = utilizationColor(util, context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x61000000),
        borderRadius: AppRadius.brLg,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          color: onCardMuted,
                          fontSize: 10,
                          height: 1.1,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          money.formatTrim(view.cardOutstanding),
                          style: theme.titleMedium?.copyWith(
                            color: onCard,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.1,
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
                    if (reminder != null) ...[
                      Text(
                        reminder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.labelSmall?.copyWith(
                          color: meterColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.hair),
                    ],
                    Text(
                      '${money.formatTrim(view.available)} left',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.labelLarge?.copyWith(
                        color: onCard,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        height: 1.1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (reminder != null) ...[
              const SizedBox(height: AppSpacing.xs),
              AppMeter(
                value: util,
                color: meterColor,
                trackColor: Colors.white.withValues(alpha: 0.22),
                height: 4,
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            _OnCardBill(view: view, money: money, muted: onCardMuted),
            if (view.isShared) ...[
              const SizedBox(height: 4),
              Text(
                '${view.siblingCount} cards pooled',
                style: theme.labelSmall?.copyWith(
                  color: onCardMuted,
                  fontSize: 10,
                  height: 1.1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OnCardBill extends StatelessWidget {
  const _OnCardBill({
    required this.view,
    required this.money,
    required this.muted,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final theme = Theme.of(context).textTheme;
    final date = card.billDueDate();

    if (card.billState == CreditCardBillState.due) {
      final overdue = card.isOverdue;
      final color = overdue ? context.outflowColor : context.warningColor;
      final when = overdue
          ? 'Overdue · ${AppDateUtils.dayMonth(date)}'
          : card.isDueToday
          ? 'Due today'
          : card.daysUntilBillDue() <= 5
          ? 'Due ${AppDateUtils.dayMonth(date)} · ${card.daysUntilBillDue()}d'
          : 'Due ${AppDateUtils.dayMonth(date)}';
      return Semantics(
        label: '${money.format(card.statementDueAmount)} $when',
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.22),
            borderRadius: AppRadius.brMd,
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Row(
              children: [
                Icon(
                  overdue ? Icons.error_outline_rounded : Icons.event_outlined,
                  size: 14,
                  color: color,
                ),
                AppGap.hXxs,
                Expanded(
                  child: Text(
                    money.formatTrim(card.statementDueAmount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Text(
                  when,
                  style: theme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (card.billState == CreditCardBillState.paid) {
      return Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 14,
            color: context.inflowColor,
          ),
          AppGap.hXxs,
          Text(
            'Paid',
            style: theme.labelLarge?.copyWith(
              color: context.inflowColor,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const Spacer(),
          Text(
            'Next ${AppDateUtils.dayMonth(card.nextDueDate())}',
            style: theme.bodySmall?.copyWith(color: muted, height: 1.1),
          ),
        ],
      );
    }

    return Row(
      children: [
        Icon(Icons.event_outlined, size: 14, color: muted),
        AppGap.hXxs,
        Text(
          'No bill due',
          style: theme.bodySmall?.copyWith(color: muted, height: 1.1),
        ),
        const Spacer(),
        Text(
          'Due day ${card.dueDay}',
          style: theme.bodySmall?.copyWith(color: muted, height: 1.1),
        ),
      ],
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

/// Colour for a utilization reminder. Ideal and Good use inflow, the middle
/// bands use warning, and anything over the limit uses outflow.
Color utilizationColor(double utilization, [BuildContext? context]) {
  final band = creditUtilizationBand(utilization);
  return switch (band) {
    CreditUtilizationBand.danger =>
      context?.outflowColor ?? const Color(0xFFF87171),
    CreditUtilizationBand.average ||
    CreditUtilizationBand.acceptable ||
    CreditUtilizationBand.risky =>
      context?.warningColor ?? const Color(0xFFFBBF24),
    _ => context?.inflowColor ?? const Color(0xFF34D399),
  };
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
