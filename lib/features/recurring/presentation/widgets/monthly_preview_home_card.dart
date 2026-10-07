import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/recurring/presentation/providers/recurring_provider.dart';

/// Surfaces pending monthly templates when a fresh month needs preview.
class MonthlyPreviewHomeCard extends ConsumerWidget {
  const MonthlyPreviewHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final pending = ref.watch(pendingRecurringForMonthProvider);
    if (pending.isEmpty) return const SizedBox.shrink();

    final money = ref.watch(currencyFormatterProvider);
    final income = pending
        .where((t) => t.isIncome)
        .fold<double>(0, (s, t) => s + t.amount);
    final expense = pending
        .where((t) => !t.isIncome)
        .fold<double>(0, (s, t) => s + t.amount);

    return CustomCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push('/monthly-preview'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSize.iconTile,
                height: AppSize.iconTile,
                decoration: BoxDecoration(
                  color: context.warningColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.brMd,
                ),
                child: Icon(
                  AppIcons.calendar,
                  color: context.warningColor,
                  size: 20,
                ),
              ),
              AppGap.hSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start this month',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.hair),
                    Text(
                      '${pending.length} monthly item${pending.length == 1 ? '' : 's'} '
                      'ready for ${AppDateUtils.monthYear(month)}',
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
          AppGap.md,
          Row(
            children: [
              Expanded(
                child: Text(
                  'In ${money.formatTrim(income)}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: context.inflowColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Out ${money.formatTrim(expense)}',
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: context.outflowColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          AppGap.sm,
          Text(
            'Preview and approve to add them to your actual track.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
        ],
      ),
    );
  }
}
