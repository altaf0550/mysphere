import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/coming_up/domain/coming_up_forecast.dart';
import 'package:mysphere/features/coming_up/presentation/providers/coming_up_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

class ComingUpHomeCard extends ConsumerWidget {
  const ComingUpHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final anchor = ref.watch(selectedMonthProvider);
    final month = forecastMonthAfter(anchor);
    final forecast = ref.watch(comingUpForecastProvider);
    final money = ref.watch(currencyFormatterProvider);
    final data = forecast.asData?.value;

    return CustomCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push('/coming-up'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSize.iconTile,
                height: AppSize.iconTile,
                decoration: BoxDecoration(
                  color: context.emiColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.brMd,
                ),
                child: Icon(
                  AppIcons.calendar,
                  color: context.emiColor,
                  size: 20,
                ),
              ),
              AppGap.hSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coming up',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.hair),
                    Text(
                      AppDateUtils.monthYear(month),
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
          if (data == null)
            Text(
              forecast.hasError
                  ? 'Could not add this up'
                  : 'Adding up your records',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _Figure(
                    label: 'You pay',
                    amount: money.formatTrim(data.youPayTotal),
                    color: context.outflowColor,
                  ),
                ),
                Expanded(
                  child: _Figure(
                    label: 'Comes in',
                    amount: money.formatTrim(data.comesInTotal),
                    color: context.inflowColor,
                  ),
                ),
                Expanded(
                  child: _Figure(
                    label: 'Pass-through',
                    amount: money.formatTrim(data.passThroughTotal),
                    color: context.emiColor,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: AppSpacing.hair),
        Text(
          amount,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
