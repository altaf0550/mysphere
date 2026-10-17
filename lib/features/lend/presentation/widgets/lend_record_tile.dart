import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_button.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

class LendRecordTile extends ConsumerWidget {
  const LendRecordTile({
    super.key,
    required this.record,
    this.linkedVendor,
    this.passThroughCaption,
    this.onTap,
    this.onLinkedTap,
    this.onEdit,
    this.onRemind,
    this.onRecordPayment,
    this.onViewSchedule,
  });

  final LendRecord record;
  final LendRecord? linkedVendor;
  final String? passThroughCaption;
  final VoidCallback? onTap;
  final VoidCallback? onLinkedTap;
  final VoidCallback? onEdit;
  final VoidCallback? onRemind;
  final VoidCallback? onRecordPayment;
  final VoidCallback? onViewSchedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = record.isLent ? context.inflowColor : context.outflowColor;
    final kindColor = _kindColor(context, record.kind);
    final money = ref.watch(currencyFormatterProvider);
    final showPay =
        record.status != LendStatus.settled && onRecordPayment != null;
    final showRemind = onRemind != null;
    final showActions = onEdit != null || onViewSchedule != null || showRemind;
    final vendor = linkedVendor;
    final isPair = vendor != null;
    final title =
        isPair && record.itemName != null && record.itemName!.trim().isNotEmpty
        ? record.itemName!.trim()
        : record.personName;

    final subtitleParts = <String>[
      if (vendor != null)
        '${record.personName} pays you · you pay ${vendor.personName}'
      else ...[
        record.isLent ? 'Owes you' : 'You owe',
        if (record.purposeGroup != null &&
            record.purposeGroup!.trim().isNotEmpty)
          record.purposeGroup!.trim(),
        if (record.itemName != null && record.itemName!.trim().isNotEmpty)
          record.itemName!.trim(),
        lendKindLabel(record.kind),
        AppDateUtils.dayMonth(record.date),
      ],
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
                      color: kindColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _kindIcon(record.kind),
                      size: 20,
                      color: kindColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isPair)
                              _PassThroughChip()
                            else
                              _StatusChip(status: record.status),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                        if (!isPair && passThroughCaption != null) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            passThroughCaption!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: context.emiColor,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                        if (record.description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            record.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (vendor != null) ...[
                _PairLeg(
                  name: record.personName,
                  label: 'Owes you',
                  amount: money.format(
                    record.status == LendStatus.settled
                        ? record.totalAmount
                        : record.remaining,
                  ),
                  color: context.inflowColor,
                  onTap: onTap,
                ),
                const SizedBox(height: AppSpacing.xs),
                _PairLeg(
                  name: vendor.personName,
                  label: 'You owe',
                  amount: money.format(
                    vendor.status == LendStatus.settled
                        ? vendor.totalAmount
                        : vendor.remaining,
                  ),
                  color: context.outflowColor,
                  onTap: onLinkedTap,
                ),
                if (showPay) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton(
                      label: 'Pay',
                      icon: Icons.payments_outlined,
                      size: AppButtonSize.small,
                      fullWidth: false,
                      color: accent,
                      onPressed: onRecordPayment,
                    ),
                  ),
                ],
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.status == LendStatus.settled
                                ? 'Settled'
                                : record.isFinance
                                ? (record
                                              .financeLedger
                                              ?.interestOnlyRemaining ==
                                          true
                                      ? 'Interest to collect'
                                      : 'Payable till today')
                                : 'Remaining',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: context.textSecondary,
                                  letterSpacing: 0.2,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            money.format(
                              record.status == LendStatus.settled
                                  ? record.totalAmount
                                  : record.remaining,
                            ),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (showPay)
                      AppButton(
                        label: 'Pay',
                        icon: Icons.payments_outlined,
                        size: AppButtonSize.small,
                        fullWidth: false,
                        color: record.isFinance ? context.warningColor : accent,
                        onPressed: onRecordPayment,
                      )
                    else
                      Text(
                        'Total ${money.format(record.totalAmount)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                  ],
                ),
              if (record.status != LendStatus.settled) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: record.progress.clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: accent.withValues(alpha: 0.12),
                    color: accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Paid ${money.format(record.paidAmount)}'
                  '${_progressSuffix(record, money)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
              if (_scheduleLine(context, money) case final line?) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: context.backgroundColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    line.$1,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: line.$2,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
              if (showActions) ...[
                const SizedBox(height: 8),
                Divider(height: 1, color: context.borderColor),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 0,
                        runSpacing: 0,
                        children: [
                          if (showRemind)
                            _ActionLink(
                              label: 'Remind',
                              icon: Icons.chat_outlined,
                              onPressed: onRemind!,
                              color: const Color(0xFF128C7E),
                            ),
                          if (onEdit != null)
                            _ActionLink(
                              label: 'Edit',
                              icon: Icons.edit_outlined,
                              onPressed: onEdit!,
                            ),
                          if (onViewSchedule != null)
                            _ActionLink(
                              label: 'Schedule',
                              icon: Icons.calendar_month_outlined,
                              onPressed: onViewSchedule!,
                            ),
                        ],
                      ),
                    ),
                    if (onViewSchedule != null || onTap != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: context.textSecondary,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _progressSuffix(LendRecord record, CurrencyFormatter money) {
    if (record.emiProgressLabel != null) {
      return ' · ${record.emiProgressLabel}';
    }
    if (record.usesReducingBalance) {
      final ledger = record.financeLedger;
      if (ledger == null) return '';
      return ' · Principal ${money.format(ledger.outstandingPrincipal)} left';
    }
    if (record.hasFinanceSchedule && record.financeTenureMonths != null) {
      final paid = record.financeInstallments.where((e) => e.isPaid).length;
      final total = record.financeTenureMonths!;
      return ' · $paid / $total months';
    }
    return '';
  }

  (String, Color)? _scheduleLine(
    BuildContext context,
    CurrencyFormatter money,
  ) {
    if (record.hasEmiSchedule) {
      final parts = <String>[
        if (record.monthlyEmiAmount != null)
          '${money.format(record.monthlyEmiAmount!)}/mo',
      ];
      final next = record.nextDueInstallment;
      if (next != null) {
        parts.add(
          'Next ${AppDateUtils.dayMonth(next.dueDate)} · ${money.format(next.needToPay)}',
        );
        final overdue = next.status == EmiInstallmentStatus.overdue;
        return (
          parts.join(' · '),
          overdue ? context.outflowColor : context.textSecondary,
        );
      }
      if (parts.isNotEmpty) {
        return (parts.join(' · '), context.textSecondary);
      }
    }

    if (record.usesReducingBalance) {
      final ledger = record.financeLedger;
      if (ledger != null && ledger.interestOnlyRemaining) {
        return (
          'Principal cleared · Collect interest ${money.format(ledger.pendingInterest)}',
          context.warningColor,
        );
      }
      final parts = <String>[
        if (ledger != null)
          'Outstanding ${money.format(ledger.outstandingPrincipal)}',
        if (record.interestRatePerHundred != null)
          '${record.interestRatePerHundred}/100 mo',
        if (record.isOpenEndedFinance) 'Open-ended',
      ];
      if (ledger != null && !ledger.isSettled && ledger.pendingInterest > 0) {
        final days = ledger.accrualDays;
        parts.add(
          days > 0
              ? 'Interest till today ${money.format(ledger.pendingInterest)} ($days days)'
              : 'Interest ${money.format(ledger.pendingInterest)}',
        );
      }
      final next = ledger?.nextInterestDueDate;
      if (next != null && record.status != LendStatus.settled) {
        parts.add('Next ${AppDateUtils.dayMonth(next)}');
        return (
          parts.join(' · '),
          record.isScheduleOverdue
              ? context.outflowColor
              : context.textSecondary,
        );
      }
      if (parts.isNotEmpty) {
        return (parts.join(' · '), context.textSecondary);
      }
    }

    if (record.hasFinanceSchedule) {
      final parts = <String>[
        if (record.principalAmount != null)
          'Principal ${money.format(record.principalAmount!)}',
        if (record.interestRatePerHundred != null)
          '${record.interestRatePerHundred}/100 mo',
      ];
      final extra = record.financeRunningExtraInterest;
      if (extra > 0) {
        final days = financeDaysPastScheduleEnd(
          schedule: record.financeInstallments,
        );
        parts.add('Extra ${money.format(extra)} after due ($days days)');
      }
      final next = record.nextDueFinanceInstallment;
      if (next != null) {
        parts.add(
          'Next ${AppDateUtils.dayMonth(next.dueDate)} · ${money.format(next.needToPay)}',
        );
      }
      if (parts.isNotEmpty) {
        return (
          parts.join(' · '),
          extra > 0 ||
                  (next != null &&
                      next.status == FinanceInstallmentStatus.overdue)
              ? context.outflowColor
              : context.textSecondary,
        );
      }
    }

    final due = record.dueDate;
    if (due != null) {
      return (
        'Due ${AppDateUtils.dayMonth(due)}',
        record.isScheduleOverdue ? context.outflowColor : context.textSecondary,
      );
    }

    return null;
  }

  static Color _kindColor(BuildContext context, LendRecordKind kind) {
    return switch (kind) {
      LendRecordKind.cash => context.inflowColor,
      LendRecordKind.emi => context.emiColor,
      LendRecordKind.cardPurchase => context.cardPurchaseColor,
      LendRecordKind.finance => context.warningColor,
    };
  }

  static IconData _kindIcon(LendRecordKind kind) {
    return switch (kind) {
      LendRecordKind.cash => Icons.payments_outlined,
      LendRecordKind.emi => Icons.credit_score_outlined,
      LendRecordKind.cardPurchase => Icons.credit_card_outlined,
      LendRecordKind.finance => Icons.account_balance_outlined,
    };
  }
}

class _ActionLink extends StatelessWidget {
  const _ActionLink({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        foregroundColor: color ?? context.textSecondary,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 15), const SizedBox(width: 4), Text(label)],
      ),
    );
  }
}

class _PairLeg extends StatelessWidget {
  const _PairLeg({
    required this.name,
    required this.label,
    required this.amount,
    required this.color,
    this.onTap,
  });

  final String name;
  final String label;
  final String amount;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 10,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                amount,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PassThroughChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.emiColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Pass-through',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.emiColor,
          fontWeight: FontWeight.w600,
        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
