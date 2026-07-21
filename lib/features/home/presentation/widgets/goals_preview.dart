import 'package:flutter/material.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

class GoalsPreview extends StatelessWidget {
  const GoalsPreview({super.key, required this.funds});

  final List<SinkingFund> funds;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sinking Funds',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          if (funds.isEmpty)
            Text(
              'Create your first fund from Settings to plan upcoming expenses.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
            )
          else
            ...funds.take(2).map(
                  (fund) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: context.inflowColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            AppIcons.piggyBank,
                            color: context.inflowColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                fund.name,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: fund.progress,
                                  minHeight: 6,
                                  backgroundColor:
                                      context.inflowColor.withValues(alpha: 0.15),
                                  color: context.inflowColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${CurrencyFormatter.format(fund.savedAmount)} / ${CurrencyFormatter.format(fund.targetAmount)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: context.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
