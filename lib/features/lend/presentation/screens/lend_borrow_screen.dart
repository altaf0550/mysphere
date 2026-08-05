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
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/lend/domain/entities/emi_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/widgets/emi_setup_section.dart';
import 'package:mysphere/features/lend/presentation/widgets/finance_setup_section.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_record_tile.dart';

class LendBorrowScreen extends ConsumerWidget {
  const LendBorrowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(filteredLendRecordsProvider);
    final filter = ref.watch(lendFilterProvider);
    final searchQuery = ref.watch(lendSearchQueryProvider);
    final hasActiveSearch = searchQuery.isNotEmpty;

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
          const SizedBox(height: 12),
          const _LendSearchBar(),
          const SizedBox(height: 8),
          _FilterChips(filter: filter, ref: ref),
          Expanded(
            child: records.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return _EmptyLendState(
                    hasActiveSearch: hasActiveSearch,
                    hasKindFilter: filter != null,
                    onClearSearch: () =>
                        ref.read(lendSearchQueryProvider.notifier).clear(),
                    onClearFilter: () =>
                        ref.read(lendFilterProvider.notifier).state = null,
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  itemCount: list.length,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemBuilder: (context, index) {
                    final record = list[index];
                    return LendRecordTile(
                      record: record,
                      onTap: () {
                        if (record.hasEmiSchedule) {
                          context.push('/lend/emi/${record.uuid}');
                        } else if (record.hasFinanceSchedule) {
                          context.push('/lend/finance/${record.uuid}');
                        } else {
                          showLendRecordSheet(context, ref, record: record);
                        }
                      },
                      onEdit: () =>
                          showLendRecordSheet(context, ref, record: record),
                      onRecordPayment: record.status == LendStatus.settled ||
                              record.hasEmiSchedule ||
                              record.hasFinanceSchedule
                          ? null
                          : () => _showPaymentSheet(context, ref, record),
                      onViewSchedule: record.hasEmiSchedule
                          ? () => context.push('/lend/emi/${record.uuid}')
                          : record.hasFinanceSchedule
                              ? () =>
                                  context.push('/lend/finance/${record.uuid}')
                              : null,
                    ).animate(delay: (index * 40).ms).fadeIn(duration: 250.ms);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showLendRecordSheet(context, ref),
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
    final currencySymbol = ref.read(currencySymbolProvider);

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
            AppTextField(
              controller: amountController,
              autofocus: true,
              variant: AppTextFieldVariant.amount,
              labelText: 'Amount',
              prefixText: '$currencySymbol ',
              icon: AppIcons.coins,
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

}

Future<bool> showLendRecordSheet(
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
    var direction = record?.direction ?? LendDirection.lent;
    var kind = record?.kind ?? LendRecordKind.cash;
    String? creditCardId = record?.creditCardId;
    String? linkedBorrowedRecordId = record?.linkedBorrowedRecordId;
    EmiSetupResult? emiSetup;
    final emiSetupKey = GlobalKey<EmiSetupSectionState>();
    FinanceSetupResult? financeSetup;
    final financeSetupKey = GlobalKey<FinanceSetupSectionState>();
    final currencySymbol = ref.read(currencySymbolProvider);

    final deleted = await AppDialogManager.showBottomSheet<bool>(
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
                  onSelectionChanged: (s) => setState(() {
                    direction = s.first;
                    if (direction != LendDirection.borrowed) {
                      creditCardId = null;
                    }
                  }),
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
                  onSelectionChanged: (s) => setState(() {
                    kind = s.first;
                    if (kind != LendRecordKind.emi &&
                        kind != LendRecordKind.cardPurchase) {
                      creditCardId = null;
                    }
                  }),
                  style: ButtonStyle(
                    backgroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        final c = switch (kind) {
                          LendRecordKind.cash => context.inflowColor,
                          LendRecordKind.emi => context.emiColor,
                          LendRecordKind.cardPurchase =>
                            context.cardPurchaseColor,
                          LendRecordKind.finance => context.warningColor,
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
                          LendRecordKind.finance => context.warningColor,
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
                AppTextField(
                  controller: nameController,
                  labelText: 'Person Name',
                  icon: AppIcons.user,
                ),
                if (kind != LendRecordKind.cash) ...[
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: itemController,
                    labelText: kind == LendRecordKind.emi
                        ? 'Item (e.g. Bike EMI)'
                        : kind == LendRecordKind.finance
                            ? 'Finance Note (optional)'
                        : 'Purchase Item',
                    icon: kind == LendRecordKind.emi
                        ? AppIcons.emi
                        : kind == LendRecordKind.finance
                            ? Icons.account_balance_outlined
                        : AppIcons.creditCard,
                  ),
                ],
                if (kind != LendRecordKind.emi && kind != LendRecordKind.finance) ...[
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: amountController,
                    variant: AppTextFieldVariant.amount,
                    labelText: 'Total Amount',
                    prefixText: '$currencySymbol ',
                    icon: AppIcons.coins,
                  ),
                ],
                if (isEdit &&
                    kind != LendRecordKind.emi &&
                    kind != LendRecordKind.finance) ...[
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: paidController,
                    variant: AppTextFieldVariant.amount,
                    labelText: 'Paid Amount',
                    prefixText: '$currencySymbol ',
                    icon: AppIcons.checkCircle,
                  ),
                ],
                if (kind == LendRecordKind.emi) ...[
                  const SizedBox(height: 16),
                  EmiSetupSection(
                    key: emiSetupKey,
                    currencySymbol: currencySymbol,
                    initial: isEdit && record.isEmi
                        ? EmiSetupInitial.fromRecord(record)
                        : null,
                    onResultChanged: (result) => emiSetup = result,
                  ),
                ],
                if (direction == LendDirection.lent &&
                    kind == LendRecordKind.emi) ...[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Pass-through vendor (optional)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Consumer(
                    builder: (context, ref, _) {
                      final all = ref.watch(lendRecordsProvider).valueOrNull ??
                          const <LendRecord>[];
                      final vendors = all
                          .where(
                            (r) =>
                                !r.isLent &&
                                r.hasEmiSchedule &&
                                r.uuid != record?.uuid,
                          )
                          .toList();
                      return DropdownButtonFormField<String?>(
                        initialValue: linkedBorrowedRecordId,
                        decoration: InputDecoration(
                          labelText: 'Pays to vendor EMI',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('None'),
                          ),
                          for (final v in vendors)
                            DropdownMenuItem<String?>(
                              value: v.uuid,
                              child: Text(
                                '${v.personName}${v.itemName != null ? ' · ${v.itemName}' : ''}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => linkedBorrowedRecordId = v),
                      );
                    },
                  ),
                ],
                if (kind == LendRecordKind.finance) ...[
                  const SizedBox(height: 16),
                  FinanceSetupSection(
                    key: financeSetupKey,
                    currencySymbol: currencySymbol,
                    initialPrincipal: record?.principalAmount,
                    initialRatePerHundred: record?.interestRatePerHundred,
                    initialTenureMonths: record?.financeTenureMonths,
                    initialStyle: record?.financeRepaymentStyle ??
                        FinanceRepaymentStyle.interestOnlyThenPrincipal,
                    initialStartDate: record?.date,
                    onChanged: (result) => financeSetup = result,
                  ),
                ],
                if (direction == LendDirection.borrowed &&
                    (kind == LendRecordKind.emi ||
                        kind == LendRecordKind.cardPurchase)) ...[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Link credit card',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final cards =
                          ref.watch(creditCardsProvider).valueOrNull ??
                              const [];
                      if (cards.isEmpty) {
                        return Text(
                          'No cards yet.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.textSecondary,
                                  ),
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('None'),
                            selected: creditCardId == null,
                            onSelected: (_) =>
                                setState(() => creditCardId = null),
                          ),
                          ...cards.map(
                            (c) => ChoiceChip(
                              label: Text(c.displayName),
                              selected: creditCardId == c.uuid,
                              onSelected: (_) =>
                                  setState(() => creditCardId = c.uuid),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
                const SizedBox(height: 20),
                AnimatedButton(
                  label: isEdit ? 'Save Changes' : 'Save Record',
                  onPressed: () async {
                    final paid =
                        double.tryParse(paidController.text.trim()) ?? 0;

                    if (nameController.text.trim().isEmpty) {
                      await AppDialogManager.error(
                        context,
                        title: 'Invalid Input',
                        message: 'Enter a valid person name.',
                      );
                      return;
                    }

                    final controller =
                        ref.read(lendControllerProvider.notifier);
                    final bool ok;

                    if (kind == LendRecordKind.emi) {
                      final setup =
                          emiSetup ?? emiSetupKey.currentState?.result;
                      if (setup == null || !setup.isValid) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid EMI Setup',
                          message:
                              'Enter total or monthly EMI, number of EMIs, and check the calculated summary.',
                        );
                        return;
                      }
                      final startDate =
                          emiSetupKey.currentState?.startDate ?? DateTime.now();

                      if (isEdit) {
                        ok = await controller.saveRecord(
                          record.copyWith(
                            personName: nameController.text.trim(),
                            totalAmount: setup.totalAmount,
                            paidAmount: record.paidAmount,
                            direction: direction,
                            kind: kind,
                            date: startDate,
                            itemName: itemController.text.trim().isEmpty
                                ? null
                                : itemController.text.trim(),
                            monthlyEmiAmount: setup.monthlyEmi,
                            totalInstallments: setup.installments,
                            creditCardId: creditCardId,
                            clearCreditCardId: creditCardId == null,
                            linkedBorrowedRecordId: linkedBorrowedRecordId,
                            clearLinkedBorrowedRecordId:
                                linkedBorrowedRecordId == null ||
                                    direction != LendDirection.lent,
                            clearItemName:
                                itemController.text.trim().isEmpty,
                            clearMonthlyEmi: false,
                            clearTotalInstallments: false,
                            clearFinance: true,
                          ),
                          installmentAmounts: setup.installmentAmounts,
                          startDate: startDate,
                        );
                      } else {
                        ok = await controller.add(
                          personName: nameController.text,
                          totalAmount: setup.totalAmount,
                          direction: direction,
                          kind: kind,
                          startDate: startDate,
                          itemName: itemController.text.trim().isEmpty
                              ? null
                              : itemController.text.trim(),
                          monthlyEmiAmount: setup.monthlyEmi,
                          totalInstallments: setup.installments,
                          installmentAmounts: setup.installmentAmounts,
                          principalAmount: null,
                          interestRatePerHundred: null,
                          financeTenureMonths: null,
                          financeRepaymentStyle: null,
                          creditCardId: creditCardId,
                          linkedBorrowedRecordId: linkedBorrowedRecordId,
                        );
                      }
                    } else if (kind == LendRecordKind.finance) {
                      final setup =
                          financeSetup ?? financeSetupKey.currentState?.result;
                      if (setup == null) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid Finance Setup',
                          message:
                              'Enter principal, monthly interest per ₹100, and a valid tenure.',
                        );
                        return;
                      }
                      final startDate =
                          financeSetupKey.currentState?.startDate ?? DateTime.now();

                      if (isEdit) {
                        ok = await controller.saveRecord(
                          record.copyWith(
                            personName: nameController.text.trim(),
                            totalAmount: setup.totalRepayableAmount,
                            paidAmount: record.paidAmount,
                            direction: direction,
                            kind: kind,
                            date: startDate,
                            itemName: itemController.text.trim().isEmpty
                                ? null
                                : itemController.text.trim(),
                            principalAmount: setup.principalAmount,
                            interestRatePerHundred: setup.ratePerHundredPerMonth,
                            financeTenureMonths: setup.tenureMonths,
                            financeRepaymentStyle: setup.style,
                            installments: const [],
                            clearItemName:
                                itemController.text.trim().isEmpty,
                            clearMonthlyEmi: true,
                            clearTotalInstallments: true,
                            clearFinance: false,
                          ),
                          startDate: startDate,
                        );
                      } else {
                        ok = await controller.add(
                          personName: nameController.text,
                          totalAmount: setup.totalRepayableAmount,
                          direction: direction,
                          kind: kind,
                          startDate: startDate,
                          itemName: itemController.text.trim().isEmpty
                              ? null
                              : itemController.text.trim(),
                          principalAmount: setup.principalAmount,
                          interestRatePerHundred: setup.ratePerHundredPerMonth,
                          financeTenureMonths: setup.tenureMonths,
                          financeRepaymentStyle: setup.style,
                          monthlyEmiAmount: null,
                          totalInstallments: null,
                        );
                      }
                    } else {
                      final amount =
                          double.tryParse(amountController.text.trim());
                      if (amount == null || amount <= 0) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid Input',
                          message: 'Enter a valid amount.',
                        );
                        return;
                      }
                      if (isEdit &&
                          (paid < 0 || paid > amount)) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid Paid Amount',
                          message: 'Paid amount must be between 0 and total.',
                        );
                        return;
                      }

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
                            creditCardId: creditCardId,
                            clearCreditCardId: creditCardId == null ||
                                kind != LendRecordKind.cardPurchase,
                            principalAmount: null,
                            interestRatePerHundred: null,
                            financeTenureMonths: null,
                            financeRepaymentStyle: null,
                            financeInstallments: const [],
                            clearItemName:
                                itemController.text.trim().isEmpty,
                            clearMonthlyEmi: true,
                            clearTotalInstallments: true,
                            clearFinance: true,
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
                          creditCardId: kind == LendRecordKind.cardPurchase
                              ? creditCardId
                              : null,
                        );
                      }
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
                      if (ok) {
                        Navigator.pop(context, true);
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
  return deleted == true;
}

class _LendSearchBar extends ConsumerStatefulWidget {
  const _LendSearchBar();

  @override
  ConsumerState<_LendSearchBar> createState() => _LendSearchBarState();
}

class _LendSearchBarState extends ConsumerState<_LendSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(lendSearchQueryProvider),
    );
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  void _onFocusChanged() => setState(() {});

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    ref.read(lendSearchQueryProvider.notifier).clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(lendSearchQueryProvider, (prev, next) {
      if (next.isEmpty && _controller.text.isNotEmpty) {
        _controller.clear();
        setState(() {});
      }
    });

    final hasText = _controller.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _focusNode.hasFocus
                ? context.inflowColor.withValues(alpha: 0.45)
                : context.borderColor,
          ),
        ),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.search,
          onChanged: (value) {
            ref.read(lendSearchQueryProvider.notifier).setQuery(value);
            setState(() {});
          },
          onTapOutside: (_) => _focusNode.unfocus(),
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: 'Search name, item, EMI, amount…',
            hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: context.textSecondary,
            ),
            suffixIcon: hasText
                ? IconButton(
                    tooltip: 'Clear',
                    onPressed: _clear,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: context.textSecondary,
                    ),
                  )
                : null,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}

class _EmptyLendState extends StatelessWidget {
  const _EmptyLendState({
    required this.hasActiveSearch,
    required this.hasKindFilter,
    required this.onClearSearch,
    required this.onClearFilter,
  });

  final bool hasActiveSearch;
  final bool hasKindFilter;
  final VoidCallback onClearSearch;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) {
    final filteredEmpty = hasActiveSearch || hasKindFilter;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              filteredEmpty ? Icons.search_off_rounded : AppIcons.lend,
              size: 48,
              color: context.textSecondary,
            ),
            const SizedBox(height: 16),
            Text(
              filteredEmpty ? 'No matching records' : 'No lend or borrow records',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              filteredEmpty
                  ? 'Try another name, item, status, or amount — or clear filters.'
                  : 'Track cash, EMI, finance, or card purchases for friends & family.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            if (filteredEmpty) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (hasActiveSearch)
                    TextButton(
                      onPressed: onClearSearch,
                      child: const Text('Clear search'),
                    ),
                  if (hasKindFilter)
                    TextButton(
                      onPressed: onClearFilter,
                      child: const Text('Clear type filter'),
                    ),
                ],
              ),
            ],
          ],
        ),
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

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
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
            money.format(amount),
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
      LendRecordKind.finance => context.warningColor,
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
