import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

class TransactionTile extends ConsumerWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.onDelete,
  });

  final Transaction transaction;
  final VoidCallback? onTap;
  final Future<bool> Function()? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = transaction.category;
    final isIncome = transaction.isIncome;
    final color = isIncome ? context.inflowColor : context.outflowColor;
    final money = ref.watch(currencyFormatterProvider);

    return Dismissible(
      key: Key(transaction.uuid),
      direction: onDelete == null
          ? DismissDirection.none
          : DismissDirection.endToStart,
      confirmDismiss: onDelete == null
          ? null
          : (_) async => await onDelete!() == true,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: context.outflowColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(AppIcons.trash, color: Colors.white),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Color(cat?.colorHex ?? 0xFF64748B)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isIncome ? AppIcons.arrowDownLeft : AppIcons.arrowUpRight,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '${cat?.name ?? 'Other'} · ${AppDateUtils.dayMonth(transaction.date)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                Text(
                  money.formatSigned(
                    transaction.amount,
                    isIncome: isIncome,
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
