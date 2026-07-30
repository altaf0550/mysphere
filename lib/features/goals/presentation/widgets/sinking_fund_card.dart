import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

class SinkingFundCard extends ConsumerWidget {
  const SinkingFundCard({
    super.key,
    required this.fund,
    this.onTap,
    this.onAddSavings,
  });

  final SinkingFund fund;
  final VoidCallback? onTap;
  final VoidCallback? onAddSavings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monthly = fund.monthlyRequired(DateTime.now());
    final money = ref.watch(currencyFormatterProvider);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: context.inflowColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      AppIcons.piggyBank,
                      color: context.inflowColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fund.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (fund.description != null &&
                            fund.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            fund.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          'Target ${AppDateUtils.full(fund.targetDate)}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${(fund.progress * 100).toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: context.inflowColor,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fund.progress,
                  minHeight: 8,
                  backgroundColor: context.inflowColor.withValues(alpha: 0.12),
                  color: context.inflowColor,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${money.format(fund.savedAmount)} / ${money.format(fund.targetAmount)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                  ),
                  Text(
                    '${money.format(monthly)}/mo needed',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                  ),
                ],
              ),
              if (onAddSavings != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onAddSavings,
                    icon: const Icon(AppIcons.add, size: 16),
                    label: const Text('Add Savings'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
