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
        onPressed: () => _showAddSheet(context, ref),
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
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Payment from ${record.personName}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.color
                        ?.withValues(alpha: 0.6),
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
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
                if (context.mounted) {
                  Navigator.pop(context);
                  if (ok) {
                    await AppDialogManager.success(
                      context,
                      title: 'Payment Recorded',
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final itemController = TextEditingController();
    final emiController = TextEditingController();
    final installmentsController = TextEditingController();
    var direction = LendDirection.lent;
    var kind = LendRecordKind.cash;

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Add Lend / Borrow',
      child: StatefulBuilder(
        builder: (context, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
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
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return context.inflowColor.withValues(alpha: 0.15);
                        }
                        return null;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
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
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          final c = switch (kind) {
                            LendRecordKind.cash => context.inflowColor,
                            LendRecordKind.emi => context.emiColor,
                            LendRecordKind.cardPurchase => context.cardPurchaseColor,
                          };
                          return c.withValues(alpha: 0.15);
                        }
                        return null;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return switch (kind) {
                            LendRecordKind.cash => context.inflowColor,
                            LendRecordKind.emi => context.emiColor,
                            LendRecordKind.cardPurchase => context.cardPurchaseColor,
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
                  if (kind == LendRecordKind.emi) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: emiController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
                    label: 'Save Record',
                    onPressed: () async {
                      final amount =
                          double.tryParse(amountController.text.trim());
                      if (amount == null ||
                          nameController.text.trim().isEmpty) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid Input',
                        );
                        return;
                      }
                      final ok = await ref
                          .read(lendControllerProvider.notifier)
                          .add(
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
                                    installmentsController.text.trim())
                                : null,
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                        if (ok) {
                          await AppDialogManager.success(
                            context,
                            title: 'Record Saved',
                          );
                        }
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
