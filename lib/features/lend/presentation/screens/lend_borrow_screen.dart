import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_shimmer.dart';
import 'package:mysphere/core/widgets/app_stagger.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/credit_cards/domain/card_linked_lend.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/lend/domain/entities/emi_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/finance_calculator.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/domain/lend_list_entries.dart';
import 'package:mysphere/features/lend/domain/whatsapp_phone.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/widgets/emi_setup_section.dart';
import 'package:mysphere/features/lend/presentation/widgets/finance_payment_sheet.dart';
import 'package:mysphere/features/lend/presentation/widgets/finance_setup_section.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_remind_sheet.dart';
import 'package:mysphere/features/lend/presentation/widgets/whatsapp_phone_field.dart';
import 'package:mysphere/features/lend/presentation/widgets/lend_record_tile.dart';

class LendBorrowScreen extends ConsumerStatefulWidget {
  const LendBorrowScreen({super.key});

  @override
  ConsumerState<LendBorrowScreen> createState() => _LendBorrowScreenState();
}

class _LendBorrowScreenState extends ConsumerState<LendBorrowScreen> {
  ProviderContainer? _container;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _container = ProviderScope.containerOf(context, listen: false);
  }

  @override
  void dispose() {
    final container = _container;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (container == null) return;
      container.read(lendFilterProvider.notifier).state = defaultLendListFilter;
      container.read(lendSearchQueryProvider.notifier).clear();
    });
    super.dispose();
  }

  void _openLendRecord(LendRecord record) {
    if (record.hasEmiSchedule) {
      context.push('/lend/emi/${record.uuid}');
    } else if (record.hasFinanceTracking) {
      context.push('/lend/finance/${record.uuid}');
    } else {
      showLendRecordSheet(context, ref, record: record);
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(filteredLendRecordsProvider);
    final allRecords =
        ref.watch(lendRecordsProvider).valueOrNull ?? const <LendRecord>[];
    final filter = ref.watch(lendFilterProvider);
    final searchQuery = ref.watch(lendSearchQueryProvider);
    final hasActiveSearch = searchQuery.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Split & Lend'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
        actions: [
          IconButton(
            tooltip: 'Interest calculator',
            onPressed: () => context.push('/tools/interest'),
            icon: const Icon(AppIcons.calculator),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SummaryStrip(),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(child: _LendSearchBar()),
                  const SizedBox(width: 8),
                  const _LendFilterButton(),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const _StatusTabs(),
            _PurposeGroupChips(allRecords: allRecords),
            if (filter.isActive) const _ActiveFilterBar(),
            const SizedBox(height: 8),
            Expanded(
              child: records.when(
                skipLoadingOnReload: true,
                skipLoadingOnRefresh: true,
                loading: () => const AppListSkeleton(),
                error: (e, _) => AppErrorState(
                  title: 'Could not load your records',
                  message: describeError(e),
                  onRetry: () => ref.invalidate(filteredLendRecordsProvider),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    final tab = filter.tabStatus;
                    final filtered = hasActiveSearch || filter.isActive;
                    final emptyTitle = filtered
                        ? 'No matching records'
                        : switch (tab) {
                            LendStatus.pending => 'Nothing pending',
                            LendStatus.partial => 'No partial records',
                            LendStatus.settled => 'No completed records',
                          };
                    final emptyMessage = filtered
                        ? 'Try another name, item, or amount — or clear filters.'
                        : switch (tab) {
                            LendStatus.pending =>
                              'Loans that have not been paid yet show up here.',
                            LendStatus.partial =>
                              'Partly paid loans show up here.',
                            LendStatus.settled => 'Settled loans show up here.',
                          };
                    return AppEmptyState(
                      icon: filtered ? Icons.search_off_rounded : AppIcons.lend,
                      title: emptyTitle,
                      message: emptyMessage,
                      actionLabel: hasActiveSearch
                          ? 'Clear search'
                          : filter.isActive
                          ? 'Clear filters'
                          : 'Add record',
                      actionIcon: (hasActiveSearch || filter.isActive)
                          ? null
                          : AppIcons.add,
                      onAction: hasActiveSearch
                          ? () => ref
                                .read(lendSearchQueryProvider.notifier)
                                .clear()
                          : filter.isActive
                          ? () => ref.read(lendFilterProvider.notifier).state =
                                filter.extrasCleared
                          : () => showLendRecordSheet(context, ref),
                    );
                  }
                  final entries = groupLinkedLendRecords(list);
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.scrollBottom,
                    ),
                    itemCount: entries.length,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final record = entry.record;
                      final vendor = entry.linkedVendor;
                      return AppStagger.item(
                        index: index,
                        child: LendRecordTile(
                          record: record,
                          linkedVendor: vendor,
                          passThroughCaption: passThroughCaption(
                            record,
                            allRecords,
                          ),
                          onTap: () => _openLendRecord(record),
                          onLinkedTap: vendor == null
                              ? null
                              : () => _openLendRecord(vendor),
                          onEdit: () =>
                              showLendRecordSheet(context, ref, record: record),
                          onRemind: record.canRemind
                              ? () => showLendRemindSheet(context, ref, record)
                              : null,
                          onRecordPayment: record.status == LendStatus.settled
                              ? null
                              : () {
                                  if (record.usesReducingBalance) {
                                    showFinancePaymentSheet(
                                      context,
                                      ref,
                                      record,
                                    );
                                  } else {
                                    _showPaymentSheet(context, ref, record);
                                  }
                                },
                          onViewSchedule: record.hasEmiSchedule
                              ? () => context.push('/lend/emi/${record.uuid}')
                              : record.hasFinanceTracking
                              ? () =>
                                    context.push('/lend/finance/${record.uuid}')
                              : null,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
    if (!record.isLent && record.hasLinkedCard && record.hasEmiSchedule) {
      await AppDialogManager.success(
        context,
        title: 'Included in the card bill',
        message:
            'This EMI is tracked here. The amount is paid when you pay the card statement.',
      );
      return;
    }

    final amountController = TextEditingController(
      text: record.isEmi && record.monthlyEmiAmount != null
          ? record.monthlyEmiAmount!.toStringAsFixed(0)
          : record.remaining.toStringAsFixed(0),
    );
    final currencySymbol = ref.read(currencySymbolProvider);

    var saving = false;
    await AppDialogManager.showBottomSheet(
      context,
      title: 'Record Payment',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: AbsorbPointer(
              absorbing: saving,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      record.isLent &&
                              (record.hasLinkedCard ||
                                  (record.linkedBorrowedRecordId != null &&
                                      record
                                          .linkedBorrowedRecordId!
                                          .isNotEmpty))
                          ? 'Collect from ${record.personName}. It covers their part of the card. Available stays the same.'
                          : 'Payment from ${record.personName}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: amountController,
                      autofocus: true,
                      enabled: !saving,
                      variant: AppTextFieldVariant.amount,
                      labelText: 'Amount',
                      prefixText: '$currencySymbol ',
                      icon: AppIcons.coins,
                    ),
                    const SizedBox(height: 20),
                    AnimatedButton(
                      label: saving ? 'Saving…' : 'Confirm Payment',
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final amount = double.tryParse(
                                amountController.text.trim(),
                              );
                              if (amount == null || amount <= 0) {
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid Amount',
                                );
                                return;
                              }
                              setState(() => saving = true);
                              final ok = await ref
                                  .read(lendControllerProvider.notifier)
                                  .recordPayment(record, amount);
                              if (!context.mounted) return;
                              if (ok) {
                                Navigator.pop(context);
                                await AppDialogManager.success(
                                  context,
                                  title: 'Payment Recorded',
                                );
                              } else {
                                setState(() => saving = false);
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
            ),
          );
        },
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
  final nameController = TextEditingController(text: record?.personName ?? '');
  final amountController = TextEditingController(
    text: record != null ? record.totalAmount.toStringAsFixed(0) : '',
  );
  final paidController = TextEditingController(
    text: record != null ? record.paidAmount.toStringAsFixed(0) : '0',
  );
  final itemController = TextEditingController(text: record?.itemName ?? '');
  final purposeGroupController = TextEditingController(
    text: record?.purposeGroup ?? '',
  );
  final descriptionController = TextEditingController(text: record?.note ?? '');
  final phoneController = TextEditingController(
    text: record?.contactPhone ?? '',
  );
  var direction = record?.direction ?? LendDirection.lent;
  var kind = record?.kind ?? LendRecordKind.cash;
  var takenGivenDate = record?.date ?? DateTime.now();
  DateTime? dueDate = record?.dueDate;
  String? creditCardId = record?.creditCardId;
  String? linkedBorrowedRecordId = record?.linkedBorrowedRecordId;
  EmiSetupResult? emiSetup;
  final emiSetupKey = GlobalKey<EmiSetupSectionState>();
  FinanceSetupResult? financeSetup;
  final financeSetupKey = GlobalKey<FinanceSetupSectionState>();
  final currencySymbol = ref.read(currencySymbolProvider);
  var saving = false;
  var deleting = false;

  final deleted = await AppDialogManager.showBottomSheet<bool>(
    context,
    title: isEdit ? 'Edit Lend / Borrow' : 'Add Lend / Borrow',
    child: StatefulBuilder(
      builder: (context, setState) {
        return PopScope(
          canPop: !saving && !deleting,
          child: AbsorbPointer(
            absorbing: saving || deleting,
            child: Padding(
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
                      if (!showsCreditCardLink(direction, kind)) {
                        creditCardId = null;
                      }
                    }),
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
                        if (states.contains(WidgetState.selected)) {
                          return context.inflowColor.withValues(alpha: 0.15);
                        }
                        return null;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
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
                      if (!showsCreditCardLink(direction, kind)) {
                        creditCardId = null;
                      }
                    }),
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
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
                      foregroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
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
                  const SizedBox(height: 8),
                  Text(
                    lendKindHint(kind),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: nameController,
                    labelText: 'Person Name',
                    icon: AppIcons.user,
                  ),
                  const SizedBox(height: 12),
                  WhatsAppPhoneField(
                    controller: phoneController,
                    nameController: nameController,
                  ),
                  const SizedBox(height: 12),
                  Consumer(
                    builder: (context, ref, _) {
                      final copy = ref.watch(appCopyProvider);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            controller: purposeGroupController,
                            labelText: copy.purposeGroupLabel,
                            hintText: copy.purposeGroupHint,
                            icon: Icons.folder_outlined,
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              copy.purposeGroupHelp,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: context.textSecondary),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  if (kind != LendRecordKind.cash) ...[
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: itemController,
                      labelText: kind == LendRecordKind.emi
                          ? 'Item (e.g. Bike EMI)'
                          : kind == LendRecordKind.finance
                          ? 'Item (optional)'
                          : 'Purchase Item',
                      icon: kind == LendRecordKind.emi
                          ? AppIcons.emi
                          : kind == LendRecordKind.finance
                          ? Icons.account_balance_outlined
                          : AppIcons.creditCard,
                    ),
                  ],
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: descriptionController,
                    labelText: 'Description (optional)',
                    hintText: 'What this was for',
                    icon: AppIcons.info,
                    maxLines: 3,
                  ),
                  if (kind != LendRecordKind.emi &&
                      kind != LendRecordKind.finance) ...[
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
                  if (kind != LendRecordKind.emi &&
                      kind != LendRecordKind.finance) ...[
                    const SizedBox(height: 12),
                    _FormDateTile(
                      label: lendTakenGivenDateLabel(direction),
                      date: takenGivenDate,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: takenGivenDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => takenGivenDate = picked);
                        }
                      },
                    ),
                  ],
                  if (kind == LendRecordKind.emi) ...[
                    const SizedBox(height: 16),
                    EmiSetupSection(
                      key: emiSetupKey,
                      currencySymbol: currencySymbol,
                      startDateLabel: lendTakenGivenDateLabel(direction),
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
                        final all =
                            ref.watch(lendRecordsProvider).valueOrNull ??
                            const <LendRecord>[];
                        final vendors = all
                            .where(
                              (r) =>
                                  !r.isLent &&
                                  r.hasEmiSchedule &&
                                  r.uuid != record?.uuid &&
                                  (creditCardId == null ||
                                      creditCardId!.isEmpty ||
                                      r.creditCardId == creditCardId),
                            )
                            .toList();
                        final vendorValue =
                            vendors.any((r) => r.uuid == linkedBorrowedRecordId)
                            ? linkedBorrowedRecordId
                            : null;
                        return DropdownButtonFormField<String?>(
                          key: ValueKey('$creditCardId-$vendorValue'),
                          initialValue: vendorValue,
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
                      startDateLabel: lendTakenGivenDateLabel(direction),
                      initialPrincipal: record?.principalAmount,
                      initialRatePerHundred: record?.interestRatePerHundred,
                      initialTenureMonths: record?.financeTenureMonths,
                      initialStyle:
                          record?.financeRepaymentStyle ??
                          FinanceRepaymentStyle.reducingBalance,
                      initialStartDate: record?.date,
                      onChanged: (result) => financeSetup = result,
                    ),
                  ],
                  if (kind != LendRecordKind.finance) ...[
                    const SizedBox(height: 12),
                    _FormDateTile(
                      label: 'Due date (optional)',
                      date: dueDate,
                      emptyLabel: 'Not set',
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: dueDate ?? takenGivenDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => dueDate = picked);
                        }
                      },
                      onClear: dueDate == null
                          ? null
                          : () => setState(() => dueDate = null),
                    ),
                  ],
                  if (showsCreditCardLink(direction, kind)) ...[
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
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.textSecondary),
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
                                onSelected: (_) => setState(() {
                                  creditCardId = c.uuid;
                                  if (direction == LendDirection.lent &&
                                      kind == LendRecordKind.emi) {
                                    final records =
                                        ref
                                            .read(lendRecordsProvider)
                                            .valueOrNull ??
                                        const <LendRecord>[];
                                    final kept = vendorOnSameCard(
                                      cardId: c.uuid,
                                      vendorId: linkedBorrowedRecordId,
                                      records: records,
                                    );
                                    linkedBorrowedRecordId =
                                        kept ??
                                        soleBorrowedEmiOnCard(
                                          cardId: c.uuid,
                                          records: records,
                                        );
                                  }
                                }),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  AnimatedButton(
                    label: saving
                        ? 'Saving…'
                        : isEdit
                        ? 'Save Changes'
                        : 'Save Record',
                    isLoading: saving,
                    onPressed: saving || deleting
                        ? null
                        : () async {
                            final paid =
                                double.tryParse(paidController.text.trim()) ??
                                0;
                            final description = descriptionController.text
                                .trim();
                            final descriptionOrNull = description.isEmpty
                                ? null
                                : description;
                            final purposeGroupRaw = purposeGroupController.text
                                .trim();
                            final purposeGroupOrNull = purposeGroupRaw.isEmpty
                                ? null
                                : purposeGroupRaw;
                            final contactPhone = storedContactPhone(
                              phoneController.text,
                            );

                            if (nameController.text.trim().isEmpty) {
                              await AppDialogManager.error(
                                context,
                                title: 'Invalid Input',
                                message: 'Enter a valid person name.',
                              );
                              return;
                            }

                            setState(() => saving = true);
                            final controller = ref.read(
                              lendControllerProvider.notifier,
                            );
                            final bool ok;

                            if (kind == LendRecordKind.emi) {
                              final setup =
                                  emiSetup ?? emiSetupKey.currentState?.result;
                              if (setup == null || !setup.isValid) {
                                if (context.mounted) {
                                  setState(() => saving = false);
                                }
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid EMI Setup',
                                  message:
                                      'Enter total or monthly EMI, number of EMIs, and check the calculated summary.',
                                );
                                return;
                              }
                              final startDate =
                                  emiSetupKey.currentState?.startDate ??
                                  DateTime.now();
                              final known =
                                  ref.read(lendRecordsProvider).valueOrNull ??
                                  const <LendRecord>[];
                              final cardToStore = storedCreditCardId(
                                direction: direction,
                                kind: kind,
                                creditCardId: creditCardId,
                              );
                              final vendorToStore =
                                  direction == LendDirection.lent
                                  ? vendorOnSameCard(
                                      cardId: cardToStore,
                                      vendorId: linkedBorrowedRecordId,
                                      records: known,
                                    )
                                  : null;

                              if (isEdit) {
                                ok = await controller.saveRecord(
                                  record.copyWith(
                                    personName: nameController.text.trim(),
                                    totalAmount: setup.totalAmount,
                                    paidAmount: record.paidAmount,
                                    direction: direction,
                                    kind: kind,
                                    date: startDate,
                                    note: descriptionOrNull,
                                    clearNote: descriptionOrNull == null,
                                    dueDate: dueDate,
                                    clearDueDate: dueDate == null,
                                    contactPhone: contactPhone,
                                    clearContactPhone: contactPhone == null,
                                    itemName: itemController.text.trim().isEmpty
                                        ? null
                                        : itemController.text.trim(),
                                    purposeGroup: purposeGroupOrNull,
                                    clearPurposeGroup:
                                        purposeGroupOrNull == null,
                                    monthlyEmiAmount: setup.monthlyEmi,
                                    totalInstallments: setup.installments,
                                    creditCardId: cardToStore,
                                    clearCreditCardId: cardToStore == null,
                                    linkedBorrowedRecordId: vendorToStore,
                                    clearLinkedBorrowedRecordId:
                                        vendorToStore == null,
                                    clearItemName: itemController.text
                                        .trim()
                                        .isEmpty,
                                    clearMonthlyEmi: false,
                                    clearTotalInstallments: false,
                                    clearFinance: true,
                                  ),
                                  installmentAmounts: setup.installmentAmounts,
                                  startDate: startDate,
                                );
                              } else {
                                ok =
                                    (await controller.add(
                                      personName: nameController.text,
                                      totalAmount: setup.totalAmount,
                                      direction: direction,
                                      kind: kind,
                                      startDate: startDate,
                                      note: descriptionOrNull,
                                      dueDate: dueDate,
                                      contactPhone: contactPhone,
                                      itemName:
                                          itemController.text.trim().isEmpty
                                          ? null
                                          : itemController.text.trim(),
                                      purposeGroup: purposeGroupOrNull,
                                      monthlyEmiAmount: setup.monthlyEmi,
                                      totalInstallments: setup.installments,
                                      installmentAmounts:
                                          setup.installmentAmounts,
                                      principalAmount: null,
                                      interestRatePerHundred: null,
                                      financeTenureMonths: null,
                                      financeRepaymentStyle: null,
                                      creditCardId: cardToStore,
                                      linkedBorrowedRecordId: vendorToStore,
                                    )) !=
                                    null;
                              }
                            } else if (kind == LendRecordKind.finance) {
                              final setup =
                                  financeSetup ??
                                  financeSetupKey.currentState?.result;
                              if (setup == null) {
                                if (context.mounted) {
                                  setState(() => saving = false);
                                }
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid Finance Setup',
                                  message:
                                      'Enter principal and monthly interest per ₹100. Tenure is optional for open-ended loans.',
                                );
                                return;
                              }
                              final startDate =
                                  financeSetupKey.currentState?.startDate ??
                                  DateTime.now();
                              final totalAmount = setup.usesReducingBalance
                                  ? setup.principalAmount
                                  : setup.totalRepayableAmount;

                              if (isEdit) {
                                ok = await controller.saveRecord(
                                  record.copyWith(
                                    personName: nameController.text.trim(),
                                    totalAmount: totalAmount,
                                    paidAmount: record.paidAmount,
                                    direction: direction,
                                    kind: kind,
                                    date: startDate,
                                    note: descriptionOrNull,
                                    clearNote: descriptionOrNull == null,
                                    dueDate: null,
                                    clearDueDate: true,
                                    contactPhone: contactPhone,
                                    clearContactPhone: contactPhone == null,
                                    itemName: itemController.text.trim().isEmpty
                                        ? null
                                        : itemController.text.trim(),
                                    purposeGroup: purposeGroupOrNull,
                                    clearPurposeGroup:
                                        purposeGroupOrNull == null,
                                    principalAmount: setup.principalAmount,
                                    interestRatePerHundred:
                                        setup.ratePerHundredPerMonth,
                                    financeTenureMonths: setup.tenureMonths,
                                    clearFinanceTenureMonths:
                                        setup.tenureMonths == null,
                                    financeRepaymentStyle: setup.style,
                                    installments: const [],
                                    clearItemName: itemController.text
                                        .trim()
                                        .isEmpty,
                                    clearMonthlyEmi: true,
                                    clearTotalInstallments: true,
                                    clearFinance: false,
                                  ),
                                  startDate: startDate,
                                );
                              } else {
                                ok =
                                    (await controller.add(
                                      personName: nameController.text,
                                      totalAmount: totalAmount,
                                      direction: direction,
                                      kind: kind,
                                      startDate: startDate,
                                      note: descriptionOrNull,
                                      dueDate: null,
                                      contactPhone: contactPhone,
                                      itemName:
                                          itemController.text.trim().isEmpty
                                          ? null
                                          : itemController.text.trim(),
                                      purposeGroup: purposeGroupOrNull,
                                      principalAmount: setup.principalAmount,
                                      interestRatePerHundred:
                                          setup.ratePerHundredPerMonth,
                                      financeTenureMonths: setup.tenureMonths,
                                      financeRepaymentStyle: setup.style,
                                      monthlyEmiAmount: null,
                                      totalInstallments: null,
                                    )) !=
                                    null;
                              }
                            } else {
                              final amount = double.tryParse(
                                amountController.text.trim(),
                              );
                              if (amount == null || amount <= 0) {
                                if (context.mounted) {
                                  setState(() => saving = false);
                                }
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid Input',
                                  message: 'Enter a valid amount.',
                                );
                                return;
                              }
                              if (isEdit && (paid < 0 || paid > amount)) {
                                if (context.mounted) {
                                  setState(() => saving = false);
                                }
                                await AppDialogManager.error(
                                  context,
                                  title: 'Invalid Paid Amount',
                                  message:
                                      'Paid amount must be between 0 and total.',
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
                                    date: takenGivenDate,
                                    note: descriptionOrNull,
                                    clearNote: descriptionOrNull == null,
                                    dueDate: dueDate,
                                    clearDueDate: dueDate == null,
                                    contactPhone: contactPhone,
                                    clearContactPhone: contactPhone == null,
                                    itemName: itemController.text.trim().isEmpty
                                        ? null
                                        : itemController.text.trim(),
                                    purposeGroup: purposeGroupOrNull,
                                    clearPurposeGroup:
                                        purposeGroupOrNull == null,
                                    creditCardId: creditCardId,
                                    clearCreditCardId:
                                        creditCardId == null ||
                                        kind != LendRecordKind.cardPurchase,
                                    principalAmount: null,
                                    interestRatePerHundred: null,
                                    financeTenureMonths: null,
                                    financeRepaymentStyle: null,
                                    financeInstallments: const [],
                                    clearItemName: itemController.text
                                        .trim()
                                        .isEmpty,
                                    clearMonthlyEmi: true,
                                    clearTotalInstallments: true,
                                    clearFinance: true,
                                  ),
                                );
                              } else {
                                ok =
                                    (await controller.add(
                                      personName: nameController.text,
                                      totalAmount: amount,
                                      direction: direction,
                                      kind: kind,
                                      startDate: takenGivenDate,
                                      note: descriptionOrNull,
                                      dueDate: dueDate,
                                      contactPhone: contactPhone,
                                      itemName:
                                          itemController.text.trim().isEmpty
                                          ? null
                                          : itemController.text.trim(),
                                      purposeGroup: purposeGroupOrNull,
                                      creditCardId:
                                          kind == LendRecordKind.cardPurchase
                                          ? creditCardId
                                          : null,
                                    )) !=
                                    null;
                              }
                            }

                            if (!context.mounted) return;
                            if (ok) {
                              Navigator.pop(context);
                              await AppDialogManager.success(
                                context,
                                title: isEdit
                                    ? 'Record Updated'
                                    : 'Record Saved',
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
                  if (isEdit) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: saving || deleting
                          ? null
                          : () async {
                              final confirmed = await AppDialogManager.confirm(
                                context,
                                title: 'Delete Record?',
                                message:
                                    'This lend/borrow record will be removed permanently.',
                                confirmLabel: 'Delete',
                              );
                              if (confirmed != true || !context.mounted) return;

                              setState(() => deleting = true);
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
                                setState(() => deleting = false);
                                await AppDialogManager.error(
                                  context,
                                  title: 'Delete Failed',
                                );
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.outflowColor,
                        side: BorderSide(color: context.outflowColor),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: deleting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: context.outflowColor,
                              ),
                            )
                          : const Text('Delete Record'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
  return deleted == true;
}

class _FormDateTile extends StatelessWidget {
  const _FormDateTile({
    required this.label,
    required this.onTap,
    this.date,
    this.emptyLabel = 'Not set',
    this.onClear,
  });

  final String label;
  final DateTime? date;
  final String emptyLabel;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
            Icon(AppIcons.calendar, size: 18, color: context.textSecondary),
            const SizedBox(width: 10),
            Expanded(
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
                    date != null ? AppDateUtils.full(date!) : emptyLabel,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: date != null ? null : context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              IconButton(
                tooltip: 'Clear',
                onPressed: onClear,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: context.textSecondary,
                ),
              )
            else
              Icon(Icons.chevron_right, color: context.textSecondary),
          ],
        ),
      ),
    );
  }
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

    final radius = BorderRadius.circular(14);

    return Material(
      color: context.surfaceColor,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          borderRadius: radius,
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
            hintStyle: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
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
            filled: false,
            isDense: true,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
          ),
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
    return records.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      loading: () => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: AppShimmer(
          child: Row(
            children: const [
              Expanded(child: ShimmerBox(height: 72, radius: 16)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 72, radius: 16)),
            ],
          ),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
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
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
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

class _StatusTabs extends ConsumerWidget {
  const _StatusTabs();

  static const _tabs = <(LendStatus, String)>[
    (LendStatus.pending, 'Pending'),
    (LendStatus.partial, 'Partial'),
    (LendStatus.settled, 'Completed'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(lendFilterProvider).tabStatus;
    final counts = ref.watch(lendStatusCountsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.fieldFillColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          children: [
            for (final tab in _tabs)
              Expanded(
                child: _StatusTab(
                  label: tab.$2,
                  count: counts.of(tab.$1),
                  selected: selected == tab.$1,
                  onTap: () {
                    if (selected == tab.$1) return;
                    HapticFeedback.selectionClick();
                    final current = ref.read(lendFilterProvider);
                    ref.read(lendFilterProvider.notifier).state = current
                        .copyWith(status: tab.$1);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusTab extends StatelessWidget {
  const _StatusTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.inflowColor;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.all(3),
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: context.isDark ? 0.22 : 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              '$label $count',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? accent : context.textSecondary,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LendFilterButton extends ConsumerWidget {
  const _LendFilterButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(lendFilterProvider);
    final active = filter.isActive;
    final accent = context.portfolioColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          showLendFilterDialog(context);
        },
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? accent.withValues(alpha: context.isDark ? 0.18 : 0.12)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? accent.withValues(alpha: 0.55)
                  : context.borderColor,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Icons.tune_rounded,
                color: active ? accent : context.textSecondary,
              ),
              if (active)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    height: 16,
                    constraints: const BoxConstraints(minWidth: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${filter.activeCount}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PurposeGroupChips extends ConsumerWidget {
  const _PurposeGroupChips({required this.allRecords});

  final List<LendRecord> allRecords;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = purposeGroupsFrom(allRecords);
    if (groups.isEmpty) return const SizedBox.shrink();

    final selected = ref.watch(lendFilterProvider).purposeGroup?.trim();

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        children: [
          for (final group in groups) ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(group),
                selected: selected == group,
                onSelected: (on) {
                  final current = ref.read(lendFilterProvider);
                  ref.read(lendFilterProvider.notifier).state = on
                      ? current.copyWith(purposeGroup: group)
                      : current.copyWith(clearPurposeGroup: true);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActiveFilterBar extends ConsumerWidget {
  const _ActiveFilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(lendFilterProvider);
    final chips = <({String label, VoidCallback onClear})>[
      if (filter.direction != null)
        (
          label: lendDirectionFilterLabel(filter.direction!),
          onClear: () => ref.read(lendFilterProvider.notifier).state = filter
              .copyWith(clearDirection: true),
        ),
      if (filter.kind != null)
        (
          label: filter.kind == LendRecordKind.cardPurchase
              ? 'Card'
              : lendKindLabel(filter.kind!),
          onClear: () => ref.read(lendFilterProvider.notifier).state = filter
              .copyWith(clearKind: true),
        ),
      if (filter.purposeGroup != null &&
          filter.purposeGroup!.trim().isNotEmpty)
        (
          label: filter.purposeGroup!.trim(),
          onClear: () => ref.read(lendFilterProvider.notifier).state = filter
              .copyWith(clearPurposeGroup: true),
        ),
      if (filter.overdueOnly)
        (
          label: 'Overdue',
          onClear: () => ref.read(lendFilterProvider.notifier).state = filter
              .copyWith(overdueOnly: false),
        ),
      if (filter.dueThisMonthOnly)
        (
          label: 'Due this month',
          onClear: () => ref.read(lendFilterProvider.notifier).state = filter
              .copyWith(dueThisMonthOnly: false),
        ),
      if (filter.linkedToCardOnly)
        (
          label: 'Linked to card',
          onClear: () => ref.read(lendFilterProvider.notifier).state = filter
              .copyWith(linkedToCardOnly: false),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final chip in chips)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(chip.label),
                        visualDensity: VisualDensity.compact,
                        onDeleted: chip.onClear,
                        onPressed: chip.onClear,
                      ),
                    ),
                ],
              ),
            ),
          ),
          TextButton(
            onPressed: () => ref.read(lendFilterProvider.notifier).state =
                filter.extrasCleared,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

Future<void> showLendFilterDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => const _LendFilterDialog(),
  );
}

class _LendFilterDialog extends ConsumerStatefulWidget {
  const _LendFilterDialog();

  @override
  ConsumerState<_LendFilterDialog> createState() => _LendFilterDialogState();
}

class _LendFilterDialogState extends ConsumerState<_LendFilterDialog> {
  late LendListFilter _draft;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(lendFilterProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Material(
          color: context.surfaceColor,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: context.borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 8, 8),
                child: Row(
                  children: [
                    Text(
                      'Filter',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(AppIcons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FilterSection(
                        title: 'Direction',
                        children: [
                          _FilterChoice(
                            label: 'All',
                            selected: _draft.direction == null,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                clearDirection: true,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'Owed to you',
                            selected: _draft.direction == LendDirection.lent,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                direction: LendDirection.lent,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'You owe',
                            selected:
                                _draft.direction == LendDirection.borrowed,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                direction: LendDirection.borrowed,
                              ),
                            ),
                          ),
                        ],
                      ),
                      _FilterSection(
                        title: 'Type',
                        children: [
                          _FilterChoice(
                            label: 'All',
                            selected: _draft.kind == null,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(clearKind: true),
                            ),
                          ),
                          _FilterChoice(
                            label: 'Cash',
                            selected: _draft.kind == LendRecordKind.cash,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                kind: LendRecordKind.cash,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'EMI',
                            selected: _draft.kind == LendRecordKind.emi,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                kind: LendRecordKind.emi,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'Card',
                            selected:
                                _draft.kind == LendRecordKind.cardPurchase,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                kind: LendRecordKind.cardPurchase,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'Finance',
                            selected: _draft.kind == LendRecordKind.finance,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                kind: LendRecordKind.finance,
                              ),
                            ),
                          ),
                        ],
                      ),
                      _FilterSection(
                        title: 'More',
                        children: [
                          _FilterChoice(
                            label: 'Overdue',
                            selected: _draft.overdueOnly,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                overdueOnly: !_draft.overdueOnly,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'Due this month',
                            selected: _draft.dueThisMonthOnly,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                dueThisMonthOnly: !_draft.dueThisMonthOnly,
                              ),
                            ),
                          ),
                          _FilterChoice(
                            label: 'Linked to a card',
                            selected: _draft.linkedToCardOnly,
                            onTap: () => setState(
                              () => _draft = _draft.copyWith(
                                linkedToCardOnly: !_draft.linkedToCardOnly,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          final cleared = _draft.extrasCleared;
                          setState(() => _draft = cleared);
                          ref.read(lendFilterProvider.notifier).state = cleared;
                          Navigator.pop(context);
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          ref.read(lendFilterProvider.notifier).state = _draft
                              .copyWith(status: _draft.tabStatus);
                          Navigator.pop(context);
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}

class _FilterChoice extends StatelessWidget {
  const _FilterChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.portfolioColor;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: context.isDark ? 0.2 : 0.12)
                : context.surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.55)
                  : context.borderColor,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? accent : context.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
