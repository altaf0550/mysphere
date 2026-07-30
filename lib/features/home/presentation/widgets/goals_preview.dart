import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

class GoalsPreview extends ConsumerWidget {
  const GoalsPreview({super.key, required this.funds});

  final List<SinkingFund> funds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    return CustomCard(
      radius: 24,
      onTap: () => context.push('/sinking-funds'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Sinking Funds',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                'Manage',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.inflowColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (funds.isEmpty)
            Text(
              'Tap to create your first fund for upcoming large payments.',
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
                              if (fund.description != null &&
                                  fund.description!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  fund.description!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: context.textSecondary),
                                ),
                              ],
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
                                '${money.format(fund.savedAmount)} / ${money.format(fund.targetAmount)}',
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
