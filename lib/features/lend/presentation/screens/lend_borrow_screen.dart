import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_record_tile.dart';

class LendBorrowScreen extends ConsumerWidget {
  const LendBorrowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(filteredLendRecordsProvider);
    final filter = ref.watch(lendFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Split & Lend'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.close),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryStrip(),
          const SizedBox(height: 8),
          _FilterChips(filter: filter, ref: ref),
          Expanded(
            child: records.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.lend,
                              size: 48, color: context.textSecondary),
                          const SizedBox(height: 16),
                          Text(
                            'No lend or borrow records',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Track cash, EMI, or card purchases for friends & family.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final record = list[index];
                    return LendRecordTile(
                      record: record,
                      onTap: () =>
                          _showRecordSheet(context, ref, record: record),
                      onRecordPayment: record.status == LendStatus.settled
                          ? null
                          : () => _showPaymentSheet(context, ref, record),
                    ).animate(delay: (index * 40).ms).fadeIn(duration: 250.ms);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRecordSheet(context, ref),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Record'),
      ),
    );
  }

  Future<void> _showPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    LendRecord record,
  ) async {
    final amountController = TextEditingController(
      text: record.isEmi && record.monthlyEmiAmount != null
          ? record.monthlyEmiAmount!.toStringAsFixed(0)
          : record.remaining.toStringAsFixed(0),
    );

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Record Payment',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Payment from ${record.personName}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '${AppConstants.currencySymbol} ',
              ),
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              label: 'Confirm Payment',
              onPressed: () async {
                final amount = double.tryParse(amountController.text.trim());
                if (amount == null || amount <= 0) {
                  await AppDialogManager.error(
                    context,
                    title: 'Invalid Amount',
                  );
                  return;
                }
                final ok = await ref
                    .read(lendControllerProvider.notifier)
                    .recordPayment(record, amount);
                if (!context.mounted) return;
                Navigator.pop(context);
                if (ok) {
                  await AppDialogManager.success(
                    context,
                    title: 'Payment Recorded',
                  );
                } else {
                  await AppDialogManager.error(
                    context,
                    title: 'Payment Failed',
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRecordSheet(
    BuildContext context,
    WidgetRef ref, {
    LendRecord? record,
  }) async {
    final isEdit = record != null;
    final nameController =
        TextEditingController(text: record?.personName ?? '');
    final amountController = TextEditingController(
      text: record != null ? record.totalAmount.toStringAsFixed(0) : '',
    );
    final paidController = TextEditingController(
      text: record != null ? record.paidAmount.toStringAsFixed(0) : '0',
    );
    final itemController =
        TextEditingController(text: record?.itemName ?? '');
    final emiController = TextEditingController(
      text: record?.monthlyEmiAmount?.toStringAsFixed(0) ?? '',
    );
    final installmentsController = TextEditingController(
      text: record?.totalInstallments?.toString() ?? '',
    );
    var direction = record?.direction ?? LendDirection.lent;
    var kind = record?.kind ?? LendRecordKind.cash;

    await AppDialogManager.showBottomSheet(
      context,
      title: isEdit ? 'Edit Lend / Borrow' : 'Add Lend / Borrow',
      child: StatefulBuilder(
        builder: (context, setState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<LendDirection>(
                  segments: const [
                    ButtonSegment(
                      value: LendDirection.lent,
                      label: Text('Lent'),
                    ),
                    ButtonSegment(
                      value: LendDirection.borrowed,
                      label: Text('Borrowed'),
                    ),
                  ],
                  selected: {direction},
                  onSelectionChanged: (s) =>
                      setState(() => direction = s.first),
                  style: ButtonStyle(
                    backgroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return context.inflowColor.withValues(alpha: 0.15);
                      }
                      return null;
                    }),
                    foregroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return context.inflowColor;
                      }
                      return context.textSecondary;
                    }),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: context.borderColor),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<LendRecordKind>(
                  segments: LendRecordKind.values
                      .map(
                        (k) => ButtonSegment(
                          value: k,
                          label: Text(lendKindLabel(k)),
                        ),
                      )
                      .toList(),
                  selected: {kind},
                  onSelectionChanged: (s) => setState(() => kind = s.first),
                  style: ButtonStyle(
                    backgroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        final c = switch (kind) {
                          LendRecordKind.cash => context.inflowColor,
                          LendRecordKind.emi => context.emiColor,
                          LendRecordKind.cardPurchase =>
                            context.cardPurchaseColor,
                        };
                        return c.withValues(alpha: 0.15);
                      }
                      return null;
                    }),
                    foregroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return switch (kind) {
                          LendRecordKind.cash => context.inflowColor,
                          LendRecordKind.emi => context.emiColor,
                          LendRecordKind.cardPurchase =>
                            context.cardPurchaseColor,
                        };
                      }
                      return context.textSecondary;
                    }),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: context.borderColor),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Person Name'),
                ),
                if (kind != LendRecordKind.cash) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: itemController,
                    decoration: InputDecoration(
                      labelText: kind == LendRecordKind.emi
                          ? 'Item (e.g. Bike EMI)'
                          : 'Purchase Item',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: kind == LendRecordKind.emi
                        ? 'Total EMI Amount'
                        : 'Total Amount',
                    prefixText: '${AppConstants.currencySymbol} ',
                  ),
                ),
                if (isEdit) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: paidController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Paid Amount',
                      prefixText: '${AppConstants.currencySymbol} ',
                    ),
                  ),
                ],
                if (kind == LendRecordKind.emi) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: emiController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Monthly EMI',
                      prefixText: '${AppConstants.currencySymbol} ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: installmentsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total Installments',
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                AnimatedButton(
                  label: isEdit ? 'Save Changes' : 'Save Record',
                  onPressed: () async {
                    final amount =
                        double.tryParse(amountController.text.trim());
                    final paid =
                        double.tryParse(paidController.text.trim()) ?? 0;
                    if (amount == null ||
                        amount <= 0 ||
                        nameController.text.trim().isEmpty) {
                      await AppDialogManager.error(
                        context,
                        title: 'Invalid Input',
                        message: 'Enter a valid person name and amount.',
                      );
                      return;
                    }
                    if (isEdit && (paid < 0 || paid > amount)) {
                      await AppDialogManager.error(
                        context,
                        title: 'Invalid Paid Amount',
                        message: 'Paid amount must be between 0 and total.',
                      );
                      return;
                    }

                    final controller =
                        ref.read(lendControllerProvider.notifier);
                    final bool ok;
                    if (isEdit) {
                      ok = await controller.saveRecord(
                        record.copyWith(
                          personName: nameController.text.trim(),
                          totalAmount: amount,
                          paidAmount: paid,
                          direction: direction,
                          kind: kind,
                          itemName: itemController.text.trim().isEmpty
                              ? null
                              : itemController.text.trim(),
                          monthlyEmiAmount: kind == LendRecordKind.emi
                              ? double.tryParse(emiController.text.trim())
                              : null,
                          totalInstallments: kind == LendRecordKind.emi
                              ? int.tryParse(
                                  installmentsController.text.trim(),
                                )
                              : null,
                          paidInstallments: kind == LendRecordKind.emi
                              ? null
                              : 0,
                          clearItemName: itemController.text.trim().isEmpty,
                          clearMonthlyEmi: kind != LendRecordKind.emi,
                          clearTotalInstallments: kind != LendRecordKind.emi,
                        ),
                      );
                    } else {
                      ok = await controller.add(
                        personName: nameController.text,
                        totalAmount: amount,
                        direction: direction,
                        kind: kind,
                        itemName: itemController.text.trim().isEmpty
                            ? null
                            : itemController.text.trim(),
                        monthlyEmiAmount: kind == LendRecordKind.emi
                            ? double.tryParse(emiController.text.trim())
                            : null,
                        totalInstallments: kind == LendRecordKind.emi
                            ? int.tryParse(
                                installmentsController.text.trim(),
                              )
                            : null,
                      );
                    }

                    if (!context.mounted) return;
                    Navigator.pop(context);
                    if (ok) {
                      await AppDialogManager.success(
                        context,
                        title: isEdit ? 'Record Updated' : 'Record Saved',
                      );
                    } else {
                      await AppDialogManager.error(
                        context,
                        title: 'Save Failed',
                      );
                    }
                  },
                ),
                if (isEdit) ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () async {
                      final confirmed = await AppDialogManager.confirm(
                        context,
                        title: 'Delete Record?',
                        message:
                            'This lend/borrow record will be removed permanently.',
                        confirmLabel: 'Delete',
                      );
                      if (confirmed != true || !context.mounted) return;

                      final ok = await ref
                          .read(lendControllerProvider.notifier)
                          .delete(record.uuid);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      if (ok) {
                        await AppDialogManager.success(
                          context,
                          title: 'Record Deleted',
                        );
                      } else {
                        await AppDialogManager.error(
                          context,
                          title: 'Delete Failed',
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.outflowColor,
                      side: BorderSide(color: context.outflowColor),
                    ),
                    child: const Text('Delete Record'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryStrip extends ConsumerWidget {
  const _SummaryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(lendRecordsProvider);
    return records.maybeWhen(
      data: (list) {
        double lent = 0;
        double borrowed = 0;
        for (final r in list.where((r) => r.status != LendStatus.settled)) {
          if (r.isLent) {
            lent += r.remaining;
          } else {
            borrowed += r.remaining;
          }
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  label: 'Owed to You',
                  amount: lent,
                  color: context.inflowColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  label: 'You Owe',
                  amount: borrowed,
                  color: context.outflowColor,
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          Text(
            CurrencyFormatter.format(amount),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.filter, required this.ref});

  final LendRecordKind? filter;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _chip(context, 'All', null),
          ...LendRecordKind.values.map(
            (k) => _chip(context, lendKindLabel(k), k),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, LendRecordKind? type) {
    final selected = filter == type;
    final accent = switch (type) {
      null => context.inflowColor,
      LendRecordKind.cash => context.inflowColor,
      LendRecordKind.emi => context.emiColor,
      LendRecordKind.cardPurchase => context.cardPurchaseColor,
    };
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(
          label,
          style: selected
              ? TextStyle(color: accent, fontWeight: FontWeight.w600)
              : null,
        ),
        selected: selected,
        onSelected: (_) {
          ref.read(lendFilterProvider.notifier).state = type;
        },
        selectedColor: accent.withValues(alpha: 0.15),
        checkmarkColor: accent,
        side: selected
            ? BorderSide(color: accent.withValues(alpha: 0.4))
            : BorderSide(color: context.borderColor),
        backgroundColor: context.surfaceColor,
      ),
    );
  }
}
