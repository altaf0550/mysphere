import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';

class CreditCardPlastic extends StatelessWidget {
  const CreditCardPlastic({
    super.key,
    required this.view,
    required this.money,
    this.onTap,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final base = Color(card.colorHex ?? 0xFF0F766E);
    final util = view.utilization;
    final utilColor = util >= 0.9
        ? const Color(0xFFF87171)
        : util >= 0.7
            ? const Color(0xFFFBBF24)
            : Colors.white;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          margin: const EdgeInsets.only(bottom: 14),
          height: 210,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                base,
                Color.lerp(base, Colors.black, 0.35)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: base.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -40,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Positioned(
                left: -20,
                bottom: -50,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            card.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        Text(
                          creditCardNetworkLabel(card.network),
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      card.bankName.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                            letterSpacing: 1.2,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      card.maskedNumber,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            letterSpacing: 2.2,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: util.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        color: utilColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ChipStat(
                            label: view.isShared ? 'This card' : 'Outstanding',
                            value: money.format(view.cardOutstanding),
                          ),
                        ),
                        Expanded(
                          child: _ChipStat(
                            label: 'Available',
                            value: money.format(view.available),
                          ),
                        ),
                        Expanded(
                          child: _ChipStat(
                            label: 'Due ${AppDateUtils.dayMonth(card.nextDueDate())}',
                            value: money.format(card.statementDueAmount),
                            emphasize: card.isDueSoon,
                          ),
                        ),
                      ],
                    ),
                    if (view.isShared) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Shared pool · ${money.format(view.groupOutstanding)} used of ${money.format(view.effectiveLimit)} · ${view.siblingCount} cards',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                      ),
                    ] else if (view.isShareablePending) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Shareable · waiting to map with another card',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipStat extends StatelessWidget {
  const _ChipStat({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: emphasize
                    ? const Color(0xFFFBBF24)
                    : Colors.white.withValues(alpha: 0.65),
              ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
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
