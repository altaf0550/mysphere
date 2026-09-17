import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

class QuickAccessSection extends ConsumerWidget {
  const QuickAccessSection({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUICK ACCESS',
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickCard(
                icon: AppIcons.lend,
                label: 'Split & Lend',
                subtitle: summary.totalBorrowedOwed > 0
                    ? 'You owe ${money.format(summary.totalBorrowedOwed)}'
                    : summary.totalLentOwed > 0
                    ? '${money.format(summary.totalLentOwed)} owed to you'
                    : 'Cash · EMI · Card',
                color: context.inflowColor,
                onTap: () => context.push('/lend'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickCard(
                icon: AppIcons.portfolio,
                label: 'Portfolio',
                subtitle: summary.investments.isNotEmpty
                    ? money.format(summary.totalPortfolioValue)
                    : 'MF · Stocks · Chit',
                color: context.portfolioColor,
                onTap: () => context.push('/investments'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickCard(
                icon: AppIcons.wallet,
                label: 'Salary Budgets',
                subtitle: 'Allocate · track · savings',
                color: context.warningColor,
                onTap: () => context.push('/budgets'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickCard(
                icon: AppIcons.creditCard,
                label: 'Credit Cards',
                subtitle: 'Cards & dues',
                color: context.cardPurchaseColor,
                onTap: () => context.push('/credit-cards'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        CustomCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          onTap: () => context.push('/tools/interest'),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.emiColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  AppIcons.calculator,
                  color: context.emiColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Interest calculator',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Simple interest · local ₹ or bank %',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.chevronRight,
                color: context.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
        ],
      ),
    );
  }
}
