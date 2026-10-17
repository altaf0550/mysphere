import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/router/app_router.dart';
import 'package:mysphere/app/theme/app_motion.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/app_sheet.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';
import 'package:mysphere/features/recurring/presentation/providers/recurring_provider.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.initialType, this.existing});

  final TransactionTypeRoute? initialType;
  final Transaction? existing;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  late String _categoryId;
  late DateTime _date;
  late PaymentMethod _paymentMethod;
  late SpendFrom _spendFrom;
  String? _creditCardId;
  String? _savingsHoldingId;
  bool _isMonthly = false;
  bool _isLoading = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _type = existing.type;
      _categoryId = existing.categoryId;
      _date = existing.date;
      _paymentMethod = existing.paymentMethod;
      _spendFrom = existing.spendFrom;
      _creditCardId = existing.creditCardId;
      _savingsHoldingId = existing.savingsHoldingId;
      _titleController.text = existing.title;
      _amountController.text = existing.amount.toStringAsFixed(
        existing.amount == existing.amount.roundToDouble() ? 0 : 2,
      );
      _noteController.text = existing.note ?? '';
    } else {
      _type = widget.initialType == TransactionTypeRoute.income
          ? TransactionType.income
          : TransactionType.expense;
      _categoryId = _type == TransactionType.income
          ? AppCategories.income.first.id
          : AppCategories.expense.first.id;
      _date = DateTime.now();
      _paymentMethod = PaymentMethod.cash;
      _spendFrom = SpendFrom.salary;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _type == TransactionType.income
        ? AppCategories.income
        : AppCategories.expense;
    final selectedCategory = categories.cast<CategoryItem?>().firstWhere(
      (c) => c?.id == _categoryId,
      orElse: () => categories.first,
    )!;
    final currencySymbol = ref.watch(currencySymbolProvider);
    final copy = ref.watch(appCopyProvider);
    final cadence = ref.watch(incomeCadenceProvider);
    final showIncomeMonthlyRepeat =
        _type == TransactionType.income && cadence.showsIncomeMonthlyRepeat;
    final showExpenseMonthlyRepeat = _type == TransactionType.expense;
    final showMonthlyRepeat =
        !_isEdit && (showIncomeMonthlyRepeat || showExpenseMonthlyRepeat);
    final effectiveMonthly =
        showMonthlyRepeat &&
        _isMonthly &&
        (_type == TransactionType.expense || cadence.showsIncomeMonthlyRepeat);
    ref.watch(investmentsProvider);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(_isEdit ? copy.editRecord : copy.addRecord),
        actions: [
          if (_isEdit)
            IconButton(
              onPressed: _delete,
              icon: Icon(AppIcons.trash, color: context.outflowColor),
              tooltip: 'Delete',
            ),
        ],
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TypeToggle(
              type: _type,
              incomeLabel: copy.income,
              expenseLabel: copy.expense,
              onChanged: (t) => setState(() {
                _type = t;
                final nextCategories = t == TransactionType.income
                    ? AppCategories.income
                    : AppCategories.expense;
                final stillValid = nextCategories.any(
                  (c) => c.id == _categoryId,
                );
                if (!stillValid) {
                  _categoryId = nextCategories.first.id;
                }
                if (t != TransactionType.expense) {
                  _spendFrom = SpendFrom.salary;
                  _savingsHoldingId = null;
                  if (!cadence.showsIncomeMonthlyRepeat) {
                    _isMonthly = false;
                  }
                }
              }),
            ),
            if (showMonthlyRepeat) ...[
              const SizedBox(height: 12),
              _RepeatToggle(
                isMonthly: effectiveMonthly,
                onChanged: (v) => setState(() => _isMonthly = v),
              ),
              if (effectiveMonthly) ...[
                const SizedBox(height: 8),
                Text(
                  IncomeCadence.monthly.incomeLogTip,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ] else if (!_isEdit && _type == TransactionType.income) ...[
              const SizedBox(height: 12),
              Text(
                cadence.incomeLogTip,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 24),
            AppTextField(
              controller: _titleController,
              labelText: 'Title',
              hintText: _type == TransactionType.income
                  ? cadence.incomeTitleHint
                  : null,
              icon: Icons.edit_outlined,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _amountController,
              variant: AppTextFieldVariant.amount,
              labelText: 'Amount',
              prefixText: '$currencySymbol ',
              hintText: '0.00',
              icon: AppIcons.coins,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: _type == TransactionType.income
                    ? context.inflowColor
                    : context.outflowColor.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 16),
            _ActionTile(
              icon: Icons.category_outlined,
              label: 'Category',
              value: selectedCategory.name,
              onTap: () => _showCategorySheet(categories),
            ),
            if (_type == TransactionType.expense) ...[
              const SizedBox(height: 8),
              _BudgetEnvelopeHint(categoryId: _categoryId),
            ],
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Payment Method',
              value: paymentMethodLabel(_paymentMethod),
              onTap: _showPaymentMethodSheet,
            ),
            if (_type == TransactionType.expense &&
                _paymentMethod == PaymentMethod.card) ...[
              const SizedBox(height: 12),
              _ActionTile(
                icon: AppIcons.creditCard,
                label: 'Charge to card',
                value: _selectedCardLabel(),
                onTap: _showCreditCardSheet,
              ),
            ],
            if (_type == TransactionType.expense &&
                _paymentMethod != PaymentMethod.card) ...[
              const SizedBox(height: 12),
              _ActionTile(
                icon: AppIcons.wallet,
                label: 'Paid from',
                value: spendFromLabel(_spendFrom),
                onTap: _showSpendFromSheet,
              ),
              const SizedBox(height: 6),
              Text(
                spendFromHint(_spendFrom),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              if (_spendFrom == SpendFrom.savings) ...[
                const SizedBox(height: 12),
                _ActionTile(
                  icon: AppIcons.piggyBank,
                  label: 'Savings pot',
                  value: _selectedSavingsLabel(),
                  onTap: _showSavingsHoldingSheet,
                ),
              ],
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _CompactActionTile(
                    icon: AppIcons.calendar,
                    label: AppDateUtils.full(_date),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _CompactActionTile(
                    icon: Icons.edit_note_outlined,
                    label: _noteController.text.trim().isEmpty
                        ? 'Add Note'
                        : 'Edit Note',
                    onTap: _showNoteSheet,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: AnimatedButton(
          label: _isEdit ? 'Save Changes' : 'Save Record',
          isLoading: _isLoading,
          onPressed: _save,
          color: context.inflowColor,
        ),
      ),
    );
  }

  Future<void> _showCategorySheet(List<CategoryItem> categories) async {
    final picked = await showAppOptionSheet<String>(
      context,
      title: 'Category',
      selected: _categoryId,
      options: [
        for (final cat in categories)
          AppSheetOption(value: cat.id, label: cat.name),
      ],
    );
    if (picked != null) setState(() => _categoryId = picked);
  }

  String _selectedCardLabel() {
    final cards = ref.read(creditCardsProvider).valueOrNull ?? const [];
    for (final c in cards) {
      if (c.uuid == _creditCardId) return c.displayName;
    }
    return 'Select card';
  }

  Future<void> _showCreditCardSheet() async {
    final cards = ref.read(creditCardsProvider).valueOrNull ?? const [];
    if (cards.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'No credit cards',
        message: 'Add a credit card first, then charge spends to it.',
      );
      return;
    }
    final picked = await showAppOptionSheet<String>(
      context,
      title: 'Credit card',
      selected: _creditCardId,
      options: [
        for (final card in cards)
          AppSheetOption(
            value: card.uuid,
            label: card.displayName,
            subtitle: card.bankName,
          ),
      ],
    );
    if (picked != null) setState(() => _creditCardId = picked);
  }

  String _selectedSavingsLabel() {
    final holdings = (ref.read(investmentsProvider).valueOrNull ?? const [])
        .where((i) => i.isSavings)
        .toList();
    final money = ref.read(currencyFormatterProvider);
    for (final h in holdings) {
      if (h.uuid == _savingsHoldingId) {
        return '${h.name} · ${money.format(h.currentValue)}';
      }
    }
    return 'Select savings';
  }

  Future<void> _showSpendFromSheet() async {
    final picked = await showAppOptionSheet<SpendFrom>(
      context,
      title: 'Paid from',
      selected: _spendFrom,
      options: [
        for (final source in SpendFrom.values)
          AppSheetOption(
            value: source,
            label: spendFromLabel(source),
            subtitle: spendFromHint(source),
          ),
      ],
    );
    if (picked != null) {
      setState(() {
        _spendFrom = picked;
        if (picked != SpendFrom.savings) _savingsHoldingId = null;
      });
    }
  }

  Future<void> _showSavingsHoldingSheet() async {
    final holdings = (ref.read(investmentsProvider).valueOrNull ?? const [])
        .where((i) => i.isSavings)
        .toList();
    if (holdings.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'No savings yet',
        message: 'Add a cash or bank / Post Office savings pot first.',
      );
      return;
    }
    final money = ref.read(currencyFormatterProvider);
    final picked = await showAppOptionSheet<String>(
      context,
      title: 'Savings pot',
      selected: _savingsHoldingId,
      options: [
        for (final h in holdings)
          AppSheetOption(
            value: h.uuid,
            label: h.name,
            subtitle:
                '${savingsPlaceLabel(h.savingsPlace ?? SavingsPlace.bank)} · ${money.format(h.currentValue)}',
          ),
      ],
    );
    if (picked != null) setState(() => _savingsHoldingId = picked);
  }

  Future<void> _showPaymentMethodSheet() async {
    final picked = await showAppOptionSheet<PaymentMethod>(
      context,
      title: 'Paid with',
      selected: _paymentMethod,
      options: [
        for (final method in PaymentMethod.values)
          AppSheetOption(value: method, label: paymentMethodLabel(method)),
      ],
    );
    if (picked != null) {
      setState(() {
        _paymentMethod = picked;
        if (picked != PaymentMethod.card) {
          _creditCardId = null;
        } else {
          _spendFrom = SpendFrom.salary;
          _savingsHoldingId = null;
        }
      });
    }
  }

  Future<void> _showNoteSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        return AnimatedPadding(
          duration: AppMotion.instant,
          curve: Curves.easeOut,
          padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: _noteController,
                  labelText: 'Note',
                  icon: Icons.edit_note_outlined,
                  maxLines: 3,
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                AnimatedButton(
                  label: 'Done',
                  onPressed: () {
                    setState(() {});
                    Navigator.pop(sheetContext);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountController.text.trim());
    final title = _titleController.text.trim();
    final note = _noteController.text.trim();

    if (amount == null || amount <= 0) {
      await AppDialogManager.error(
        context,
        title: 'Invalid Amount',
        message: 'Please enter a valid amount greater than zero.',
      );
      return;
    }
    if (title.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Title Required',
        message: 'Please enter a title for this transaction.',
      );
      return;
    }
    if (_type == TransactionType.expense &&
        _paymentMethod == PaymentMethod.card &&
        (_creditCardId == null || _creditCardId!.isEmpty)) {
      await AppDialogManager.error(
        context,
        title: 'Select a card',
        message: 'Card payment must be linked to one of your credit cards.',
      );
      return;
    }
    if (_type == TransactionType.expense &&
        _paymentMethod != PaymentMethod.card &&
        _spendFrom == SpendFrom.savings) {
      if (_savingsHoldingId == null || _savingsHoldingId!.isEmpty) {
        await AppDialogManager.error(
          context,
          title: 'Select savings',
          message: 'Choose the cash or bank pot this spend comes from.',
        );
        return;
      }
      final holdings = ref.read(investmentsProvider).valueOrNull ?? const [];
      for (final h in holdings) {
        if (h.uuid != _savingsHoldingId || !h.isSavings) continue;
        var available = h.currentValue;
        final existing = widget.existing;
        if (existing != null &&
            existing.spendFrom == SpendFrom.savings &&
            existing.savingsHoldingId == h.uuid) {
          available += existing.amount;
        }
        if (amount > available + 0.001) {
          final money = ref.read(currencyFormatterProvider);
          await AppDialogManager.error(
            context,
            title: 'Not enough savings',
            message: '${h.name} has ${money.format(available)}.',
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);
    final controller = ref.read(transactionControllerProvider.notifier);
    final recurring = ref.read(recurringControllerProvider.notifier);
    final cadence = ref.read(incomeCadenceProvider);
    final saveAsMonthly =
        _isMonthly &&
        (_type == TransactionType.expense || cadence.showsIncomeMonthlyRepeat);
    final bool success;
    if (_isEdit) {
      success = await controller.saveTransaction(
        widget.existing!.copyWith(
          title: title,
          amount: amount,
          type: _type,
          categoryId: _categoryId,
          date: _date,
          note: note.isEmpty ? null : note,
          clearNote: note.isEmpty,
          paymentMethod: _paymentMethod,
          creditCardId: _paymentMethod == PaymentMethod.card
              ? _creditCardId
              : null,
          clearCreditCardId: _paymentMethod != PaymentMethod.card,
          spendFrom: _type == TransactionType.expense
              ? _spendFrom
              : SpendFrom.salary,
          savingsHoldingId:
              _type == TransactionType.expense &&
                  _spendFrom == SpendFrom.savings
              ? _savingsHoldingId
              : null,
          clearSavingsHoldingId:
              _type != TransactionType.expense ||
              _spendFrom != SpendFrom.savings,
        ),
      );
    } else {
      String? templateId;
      if (saveAsMonthly) {
        final template = await recurring.saveTemplate(
          title: title,
          amount: amount,
          type: _type,
          categoryId: _categoryId,
          dayOfMonth: _date.day.clamp(1, 28),
          note: note.isEmpty ? null : note,
          paymentMethod: _paymentMethod,
          creditCardId: _creditCardId,
          spendFrom: _spendFrom,
          savingsHoldingId: _savingsHoldingId,
        );
        if (template == null) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          await AppDialogManager.error(
            context,
            title: 'Save Failed',
            message: 'Could not save the monthly template. Please try again.',
          );
          return;
        }
        templateId = template.uuid;
      }
      success = await controller.add(
        title: title,
        amount: amount,
        type: _type,
        categoryId: _categoryId,
        date: _date,
        note: note.isEmpty ? null : note,
        paymentMethod: _paymentMethod,
        creditCardId: _creditCardId,
        spendFrom: _spendFrom,
        savingsHoldingId: _savingsHoldingId,
        recurringTemplateId: templateId,
      );
      if (success && templateId != null) {
        // This month is already logged — mark the occurrence approved.
        final month = DateTime(_date.year, _date.month);
        await ref
            .read(recurringRepositoryProvider)
            .upsertOccurrence(
              RecurringOccurrence(
                templateId: templateId,
                monthKey: budgetMonthKey(month),
                status: RecurringOccurrenceStatus.approved,
                updatedAt: DateTime.now(),
              ),
            );
      }
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      await AppDialogManager.success(
        context,
        title: _isEdit
            ? 'Record Updated'
            : saveAsMonthly
            ? 'Monthly item saved'
            : _type == TransactionType.income
            ? 'Income Added'
            : 'Expense Added',
      );
      if (mounted) context.pop();
    } else {
      await AppDialogManager.error(
        context,
        title: 'Save Failed',
        message: 'Could not save the transaction. Please try again.',
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await AppDialogManager.confirm(
      context,
      title: 'Delete record?',
      message: 'This action cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    final ok = await ref
        .read(transactionControllerProvider.notifier)
        .delete(widget.existing!.uuid);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (ok) {
      await AppDialogManager.success(context, title: 'Record deleted');
      if (mounted) context.pop();
    } else {
      await AppDialogManager.error(
        context,
        title: 'Delete Failed',
        message: 'Could not delete the transaction. Please try again.',
      );
    }
  }
}

class _BudgetEnvelopeHint extends ConsumerWidget {
  const _BudgetEnvelopeHint({required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = ref.watch(currencyFormatterProvider);
    final view = ref.watch(monthBudgetViewProvider).valueOrNull;
    if (view == null) return const SizedBox.shrink();

    CategoryDiscipline? row;
    for (final c in view.categories) {
      if (c.categoryId == categoryId) {
        row = c;
        break;
      }
    }
    if (row == null || row.limit == null) {
      return Text(
        'No envelope yet — open Salary Budgets and allocate this month.',
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
      );
    }

    final color = row.isOver
        ? context.outflowColor
        : row.status == BudgetDisciplineStatus.near
        ? context.warningColor
        : context.inflowColor;
    final text = row.isOver
        ? 'Over by ${money.format(row.overspend)} — covering from savings'
        : '${money.format(row.spare)} left in this month’s ${AppCategories.findById(categoryId)?.name ?? 'budget'}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
          boxShadow: [context.cardShadow],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: context.backgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: context.textSecondary, size: 20),
            ),
            const SizedBox(width: 12),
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
                    value,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: context.textSecondary),
          ],
        ),
      ),
    );
  }
}

class _CompactActionTile extends StatelessWidget {
  const _CompactActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
          boxShadow: [context.cardShadow],
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: context.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepeatToggle extends StatelessWidget {
  const _RepeatToggle({required this.isMonthly, required this.onChanged});

  final bool isMonthly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleButton(
              label: 'One-time',
              selected: !isMonthly,
              color: context.portfolioColor,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ToggleButton(
              label: 'Monthly',
              selected: isMonthly,
              color: context.emiColor,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({
    required this.type,
    required this.onChanged,
    this.incomeLabel = 'Income',
    this.expenseLabel = 'Expense',
  });

  final TransactionType type;
  final ValueChanged<TransactionType> onChanged;
  final String incomeLabel;
  final String expenseLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleButton(
              label: incomeLabel,
              selected: type == TransactionType.income,
              color: context.inflowColor,
              onTap: () => onChanged(TransactionType.income),
            ),
          ),
          Expanded(
            child: _ToggleButton(
              label: expenseLabel,
              selected: type == TransactionType.expense,
              color: context.outflowColor,
              onTap: () => onChanged(TransactionType.expense),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: selected ? Colors.white : context.textSecondary,
          ),
        ),
      ),
    );
  }
}
