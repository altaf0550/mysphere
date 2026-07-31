import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

class LendRecordTile extends ConsumerWidget {
  const LendRecordTile({
    super.key,
    required this.record,
    this.onTap,
    this.onEdit,
    this.onRecordPayment,
    this.onViewSchedule,
  });

  final LendRecord record;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRecordPayment;
  final VoidCallback? onViewSchedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = record.isLent ? context.inflowColor : context.outflowColor;
    final money = ref.watch(currencyFormatterProvider);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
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
                children: [
                  _KindBadge(kind: record.kind),
                  const Spacer(),
                  _StatusChip(status: record.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.personName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (record.itemName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            record.itemName!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          '${record.isLent ? 'Owes you' : 'You owe'} · ${AppDateUtils.dayMonth(record.date)}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        money.format(record.remaining),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        'of ${money.format(record.totalAmount)}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: context.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: record.progress,
                  minHeight: 6,
                  backgroundColor: color.withValues(alpha: 0.15),
                  color: color,
                ),
              ),
              if (record.emiProgressLabel != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${money.format(record.monthlyEmiAmount ?? 0)}/mo',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    Text(
                      record.emiProgressLabel!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                  ],
                ),
                if (record.nextDueInstallment != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Next due: ${AppDateUtils.dayMonth(record.nextDueInstallment!.dueDate)} · ${money.format(record.nextDueInstallment!.needToPay)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: record.nextDueInstallment!.status ==
                                  EmiInstallmentStatus.overdue
                              ? context.outflowColor
                              : context.textSecondary,
                        ),
                  ),
                ],
              ],
              if (record.hasFinanceSchedule) ...[
                const SizedBox(height: 8),
                Text(
                  '${money.format(record.principalAmount ?? 0)} @ ${record.interestRatePerHundred ?? 0}/100 per month',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (record.nextDueFinanceInstallment != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Next due: ${AppDateUtils.dayMonth(record.nextDueFinanceInstallment!.dueDate)} · ${money.format(record.nextDueFinanceInstallment!.needToPay)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: record.nextDueFinanceInstallment!.status ==
                                  FinanceInstallmentStatus.overdue
                              ? context.outflowColor
                              : context.textSecondary,
                        ),
                  ),
                ],
              ],
              if (onEdit != null || onViewSchedule != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      if (onEdit != null)
                        TextButton(
                          onPressed: onEdit,
                          child: const Text('Edit'),
                        ),
                      if (onViewSchedule != null)
                        TextButton(
                          onPressed: onViewSchedule,
                          child: Text(
                            record.hasFinanceSchedule
                                ? 'View Finance Schedule'
                                : 'View EMI Schedule',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (record.status != LendStatus.settled &&
                  onRecordPayment != null &&
                  !record.hasEmiSchedule &&
                  !record.hasFinanceSchedule) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onRecordPayment,
                    child: const Text('Record Payment'),
                  ),
                ),
              ],
              if (record.status != LendStatus.settled &&
                  onRecordPayment != null &&
                  record.hasFinanceSchedule) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onRecordPayment,
                    child: const Text('Record Finance Payment'),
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

class _KindBadge extends StatelessWidget {
  const _KindBadge({required this.kind});

  final LendRecordKind kind;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (kind) {
      LendRecordKind.cash => (Icons.payments_outlined, context.inflowColor),
      LendRecordKind.emi => (Icons.credit_score_outlined, context.emiColor),
      LendRecordKind.cardPurchase => (Icons.credit_card_outlined, context.cardPurchaseColor),
      LendRecordKind.finance => (Icons.account_balance_outlined, context.warningColor),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            lendKindLabel(kind),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final LendStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      LendStatus.pending => ('Pending', context.outflowColor),
      LendStatus.partial => ('Partial', context.warningColor),
      LendStatus.settled => ('Settled', context.inflowColor),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}
