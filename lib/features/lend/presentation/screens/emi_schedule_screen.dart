import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/screens/lend_borrow_screen.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_remind_sheet.dart';

String? _statementEmiNote(LendRecord record, List<LendRecord> all) {
  if (record.isLent) {
    final linked = record.linkedBorrowedRecordId;
    final hasVendor = linked != null && linked.isNotEmpty;
    if (!record.hasLinkedCard && !hasVendor) return null;
    if (record.hasLinkedCard) {
      return 'Collect from ${record.personName}. It covers their part of the card. Available stays the same.';
    }
    var name = 'their EMI';
    for (final other in all) {
      if (other.uuid == linked) {
        name = other.personName;
        break;
      }
    }
    return 'Collect from ${record.personName}. It covers their part of $name. Available stays the same.';
  }
  if (!record.hasLinkedCard) return null;
  return 'This EMI is tracked here. The amount is paid when you pay the card statement.';
}

class EmiScheduleScreen extends ConsumerStatefulWidget {
  const EmiScheduleScreen({super.key, required this.recordUuid});

  final String recordUuid;

  @override
  ConsumerState<EmiScheduleScreen> createState() => _EmiScheduleScreenState();
}

class _EmiScheduleScreenState extends ConsumerState<EmiScheduleScreen> {
  LendRecord? _lastRecord;

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(lendRecordsProvider);
    return records.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      loading: () => _lastRecord == null
          ? const Scaffold(body: AppListSkeleton())
          : _EmiScheduleBody(record: _lastRecord!),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          title: 'Could not load this schedule',
          message: describeError(e),
          onRetry: () => ref.invalidate(lendRecordsProvider),
        ),
      ),
      data: (list) {
        LendRecord? record;
        for (final item in list) {
          if (item.uuid == widget.recordUuid && item.hasEmiSchedule) {
            record = item;
            break;
          }
        }
        if (record != null) _lastRecord = record;
        final shown = record ?? _lastRecord;
        if (shown == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/lend');
          });
          return const Scaffold(body: SizedBox.shrink());
        }
        return _EmiScheduleBody(record: shown);
      },
    );
  }
}

class _EmiScheduleBody extends ConsumerWidget {
  const _EmiScheduleBody({required this.record});

  final LendRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final accent = record.isLent ? context.inflowColor : context.outflowColor;
    final nextDue = record.nextDueInstallment;
    final all =
        ref.watch(lendRecordsProvider).valueOrNull ?? const <LendRecord>[];
    final statementNote = _statementEmiNote(record, all);

    return Scaffold(
      appBar: AppBar(
        title: Text(record.itemName ?? 'EMI Schedule'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
        actions: [
          if (record.canRemind)
            IconButton(
              tooltip: 'Remind on WhatsApp',
              onPressed: () => showLendRemindSheet(context, ref, record),
              icon: const Icon(Icons.chat_outlined),
            ),
          IconButton(
            tooltip: 'Edit EMI',
            onPressed: () async {
              final deleted = await showLendRecordSheet(
                context,
                ref,
                record: record,
              );
              if (deleted && context.mounted) context.go('/lend');
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete EMI',
            onPressed: () => _deleteRecord(context, ref, record),
            icon: Icon(AppIcons.trash, color: context.outflowColor),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                _HeaderCard(record: record, accent: accent, money: money),
                if (statementNote != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    statementNote,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (nextDue != null) ...[
                  _NextDueBanner(
                    installment: nextDue,
                    personName: record.personName,
                    accent: accent,
                    money: money,
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  'EMI Schedule',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _ScheduleTableHeader(money: money),
                ...record.installments.map(
                  (emi) => _InstallmentRow(
                    emi: emi,
                    money: money,
                    onTap: () {
                      if (!record.isLent && record.hasLinkedCard) {
                        _showIncludedInStatement(context, statementNote);
                        return;
                      }
                      _showPaymentSheet(context, ref, record, emi);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteRecord(
    BuildContext context,
    WidgetRef ref,
    LendRecord record,
  ) async {
    final confirmed = await AppDialogManager.confirm(
      context,
      title: 'Delete EMI?',
      message: 'This EMI record and its schedule will be removed permanently.',
      confirmLabel: 'Delete',
    );
    if (confirmed != true || !context.mounted) return;

    final ok = await ref
        .read(lendControllerProvider.notifier)
        .delete(record.uuid);
    if (!context.mounted) return;
    if (ok) {
      await AppDialogManager.success(context, title: 'EMI Deleted');
      if (context.mounted) context.go('/lend');
    } else {
      await AppDialogManager.error(context, title: 'Delete Failed');
    }
  }

  Future<void> _showIncludedInStatement(
    BuildContext context,
    String? note,
  ) async {
    await AppDialogManager.success(
      context,
      title: 'Included in the card bill',
      message:
          note ??
          'This EMI is tracked here. The amount is paid when you pay the card statement.',
    );
  }

  Future<void> _showPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    LendRecord record,
    EmiInstallment emi,
  ) async {
    final money = ref.read(currencyFormatterProvider);
    final currencySymbol = ref.read(currencySymbolProvider);
    final addonController = TextEditingController(
      text: _formatAmount(emi.addonAmount),
    );
    final paidController = TextEditingController(
      text: _formatAmount(emi.paidAmount),
    );
    var paidDate = emi.paidDate ?? DateTime.now();
    final noteController = TextEditingController(text: emi.note ?? '');
    final coversCard =
        record.isLent &&
        (record.hasLinkedCard ||
            (record.linkedBorrowedRecordId != null &&
                record.linkedBorrowedRecordId!.isNotEmpty));
    var passThrough = emi.isPassThrough || coversCard;

    double needToPay() {
      final addon = double.tryParse(addonController.text.trim()) ?? 0;
      return emi.baseEmi + addon;
    }

    final initialDue = emi.baseEmi + emi.addonAmount;
    var payMode =
        emi.paidAmount > 0 && (emi.paidAmount - initialDue).abs() > 0.001
        ? _EmiPayMode.custom
        : _EmiPayMode.full;
    var saving = false;

    void applyFullAmount() {
      final due = needToPay();
      paidController.text = _formatAmount(due);
    }

    if (payMode == _EmiPayMode.full && emi.paidAmount == 0) {
      applyFullAmount();
    }

    await AppDialogManager.showBottomSheet(
      context,
      title: 'EMI #${emi.number}',
      child: StatefulBuilder(
        builder: (context, setState) {
          final due = needToPay();
          return PopScope(
            canPop: !saving,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(label: 'Base EMI', value: money.format(emi.baseEmi)),
                  _InfoRow(
                    label: 'Due Date',
                    value: AppDateUtils.full(emi.dueDate),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: addonController,
                    variant: AppTextFieldVariant.amount,
                    labelText: 'Add-on (penalty / extra)',
                    prefixText: '$currencySymbol ',
                    hintText: '0',
                    icon: Icons.add_circle_outline,
                    onChanged: (_) {
                      setState(() {
                        if (payMode == _EmiPayMode.full) applyFullAmount();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Amount Paid',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _PayModeChip(
                          selected: payMode == _EmiPayMode.full,
                          title: 'Need to Pay',
                          subtitle: money.format(due),
                          accent: context.emiColor,
                          onTap: () {
                            setState(() {
                              payMode = _EmiPayMode.full;
                              applyFullAmount();
                              FocusScope.of(context).unfocus();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PayModeChip(
                          selected: payMode == _EmiPayMode.custom,
                          title: 'Custom',
                          subtitle: 'Enter manually',
                          accent: context.emiColor,
                          onTap: () {
                            setState(() {
                              payMode = _EmiPayMode.custom;
                              if (paidController.text.trim().isEmpty) {
                                paidController.clear();
                              }
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: paidController,
                    variant: AppTextFieldVariant.amount,
                    labelText: payMode == _EmiPayMode.full
                        ? 'Paying full due'
                        : 'Custom amount',
                    prefixText: '$currencySymbol ',
                    hintText: due.toStringAsFixed(0),
                    icon: AppIcons.checkCircle,
                    readOnly: payMode == _EmiPayMode.full,
                    autofocus:
                        payMode == _EmiPayMode.custom && emi.paidAmount == 0,
                    onTap: payMode == _EmiPayMode.full
                        ? () {
                            setState(() {
                              payMode = _EmiPayMode.custom;
                            });
                          }
                        : null,
                    onChanged: (_) {
                      if (payMode == _EmiPayMode.full) {
                        setState(() => payMode = _EmiPayMode.custom);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: paidDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => paidDate = picked);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            AppIcons.calendar,
                            size: 18,
                            color: context.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Paid Date',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: context.textSecondary),
                                ),
                                Text(
                                  AppDateUtils.full(paidDate),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: context.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: noteController,
                    labelText: 'Note (optional)',
                    icon: Icons.edit_note_outlined,
                    maxLines: 2,
                  ),
                  if (record.isLent) ...[
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pass-through'),
                      subtitle: Text(
                        coversCard
                            ? 'Collect and forward. Covers their part of the card. Available stays the same.'
                            : 'Not my money · won’t change Available',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                      value: passThrough,
                      activeThumbColor: context.emiColor,
                      onChanged: coversCard
                          ? null
                          : (v) => setState(() => passThrough = v),
                    ),
                  ],
                  const SizedBox(height: 20),
                  AnimatedButton(
                    label: saving
                        ? 'Saving…'
                        : payMode == _EmiPayMode.full
                        ? 'Pay ${money.format(due)}'
                        : 'Save Payment',
                    color: context.emiColor,
                    isLoading: saving,
                    onPressed: saving
                        ? null
                        : () async {
                            final addon =
                                double.tryParse(addonController.text.trim()) ??
                                0;
                            final paid = payMode == _EmiPayMode.full
                                ? due
                                : double.tryParse(paidController.text.trim()) ??
                                      0;
                            if (paid < 0) {
                              await AppDialogManager.error(
                                context,
                                title: 'Invalid Amount',
                                message: 'Paid amount cannot be negative.',
                              );
                              return;
                            }
                            setState(() => saving = true);
                            final ok = await ref
                                .read(lendControllerProvider.notifier)
                                .recordEmiPayment(
                                  record,
                                  emi.number,
                                  addonAmount: addon,
                                  paidAmount: paid,
                                  paidDate: paidDate,
                                  note: noteController.text.trim(),
                                  logAgainstSalary: !passThrough,
                                  isPassThrough: passThrough,
                                );
                            if (!context.mounted) return;
                            if (ok) {
                              Navigator.pop(context);
                              final forwarded = passThrough && coversCard;
                              await AppDialogManager.success(
                                context,
                                title: forwarded
                                    ? 'Collected'
                                    : 'EMI #${emi.number} Updated',
                                message: forwarded
                                    ? 'This covers their part of the card. Available stays the same.'
                                    : null,
                              );
                            } else {
                              setState(() => saving = false);
                              await AppDialogManager.error(
                                context,
                                title: 'Save Failed',
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatAmount(double value) {
    if (value == 0) return '';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }
}

enum _EmiPayMode { full, custom }

class _PayModeChip extends StatelessWidget {
  const _PayModeChip({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.12)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.45)
                  : context.borderColor,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 16,
                    color: selected ? accent : context.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: selected ? accent : context.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: selected ? accent : context.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.record,
    required this.accent,
    required this.money,
  });

  final LendRecord record;
  final Color accent;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            record.personName,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (record.itemName != null) ...[
            const SizedBox(height: 4),
            Text(
              record.itemName!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ],
          if (record.description != null) ...[
            const SizedBox(height: 4),
            Text(
              record.description!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: lendTakenGivenOnLabel(record.direction),
                  value: AppDateUtils.full(record.startDate),
                ),
              ),
              Expanded(
                child: _StatTile(
                  label: 'Monthly EMI',
                  value: money.format(record.monthlyEmiAmount ?? 0),
                ),
              ),
            ],
          ),
          if (record.dueDate != null) ...[
            const SizedBox(height: 8),
            _StatTile(
              label: 'Due date',
              value: AppDateUtils.full(record.dueDate!),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Total Paid',
                  value: money.format(record.paidAmount),
                  valueColor: accent,
                ),
              ),
              Expanded(
                child: _StatTile(
                  label: 'Remaining',
                  value: money.format(record.remaining),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: record.progress,
              minHeight: 6,
              backgroundColor: accent.withValues(alpha: 0.15),
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            record.emiProgressLabel ?? '',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _NextDueBanner extends StatelessWidget {
  const _NextDueBanner({
    required this.installment,
    required this.personName,
    required this.accent,
    required this.money,
  });

  final EmiInstallment installment;
  final String personName;
  final Color accent;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final isOverdue = installment.status == EmiInstallmentStatus.overdue;
    final color = isOverdue ? context.outflowColor : accent;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            isOverdue ? Icons.warning_amber_rounded : Icons.event_outlined,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOverdue
                      ? 'EMI #${installment.number} Overdue'
                      : 'Next Due: EMI #${installment.number}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${AppDateUtils.full(installment.dueDate)} · ${money.format(installment.needToPay)} due from $personName',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleTableHeader extends StatelessWidget {
  const _ScheduleTableHeader({required this.money});

  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: const [
          _HeaderCell('#', flex: 1),
          _HeaderCell('EMI', flex: 2),
          _HeaderCell('Add-on', flex: 2),
          _HeaderCell('Due', flex: 2),
          _HeaderCell('Paid', flex: 2),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.label, {required this.flex});

  final String label;
  final int flex;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.emi,
    required this.money,
    required this.onTap,
  });

  final EmiInstallment emi;
  final CurrencyFormatter money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (emi.status) {
      EmiInstallmentStatus.paid => context.inflowColor,
      EmiInstallmentStatus.partial => context.warningColor,
      EmiInstallmentStatus.overdue => context.outflowColor,
      EmiInstallmentStatus.pending => context.textSecondary,
    };

    return Material(
      color: context.surfaceColor,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: context.borderColor),
              right: BorderSide(color: context.borderColor),
              bottom: BorderSide(color: context.borderColor),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _DataCell('${emi.number}', flex: 1, bold: true),
                  _DataCell(money.format(emi.baseEmi), flex: 2),
                  _DataCell(
                    emi.addonAmount == 0 ? '—' : money.format(emi.addonAmount),
                    flex: 2,
                    color: emi.addonAmount > 0
                        ? context.outflowColor
                        : context.inflowColor,
                  ),
                  _DataCell(money.format(emi.needToPay), flex: 2, bold: true),
                  _DataCell(
                    emi.paidAmount == 0 ? '—' : money.format(emi.paidAmount),
                    flex: 2,
                    color: statusColor,
                    bold: emi.paidAmount > 0,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  _StatusPill(status: emi.status),
                  const SizedBox(width: 8),
                  Text(
                    'Due ${AppDateUtils.dayMonth(emi.dueDate)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                  if (emi.paidDate != null) ...[
                    Text(
                      ' · Paid ${AppDateUtils.dayMonth(emi.paidDate!)}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                  if (emi.isPassThrough && emi.paidAmount > 0) ...[
                    Text(
                      ' · Pass-through',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.emiColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ] else if (emi.settledWithStatement &&
                      emi.paidAmount > 0) ...[
                    Text(
                      ' · In statement',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.emiColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DataCell extends StatelessWidget {
  const _DataCell(
    this.value, {
    required this.flex,
    this.color,
    this.bold = false,
  });

  final String value;
  final int flex;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final EmiInstallmentStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      EmiInstallmentStatus.paid => ('Paid', context.inflowColor),
      EmiInstallmentStatus.partial => ('Partial', context.warningColor),
      EmiInstallmentStatus.overdue => ('Overdue', context.outflowColor),
      EmiInstallmentStatus.pending => ('Pending', context.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
