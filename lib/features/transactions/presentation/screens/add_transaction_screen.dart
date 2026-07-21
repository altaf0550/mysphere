import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/router/app_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.initialType});

  final TransactionTypeRoute? initialType;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  String _categoryId = AppCategories.expense.first.id;
  DateTime _date = DateTime.now();
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType == TransactionTypeRoute.income
        ? TransactionType.income
        : TransactionType.expense;
    _categoryId = _type == TransactionType.income
        ? AppCategories.income.first.id
        : AppCategories.expense.first.id;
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TypeToggle(
              type: _type,
              onChanged: (t) => setState(() {
                _type = t;
                _categoryId = t == TransactionType.income
                    ? AppCategories.income.first.id
                    : AppCategories.expense.first.id;
              }),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 16),
            Text(
              'Amount',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.left,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: _type == TransactionType.income
                        ? context.inflowColor
                        : context.outflowColor.withValues(alpha: 0.85),
                  ),
              decoration: InputDecoration(
                prefixText: '${AppConstants.currencySymbol} ',
                hintText: '0.00',
              ),
            ),
            const SizedBox(height: 16),
            _ActionTile(
              icon: Icons.category_outlined,
              label: 'Category',
              value: categories.firstWhere((c) => c.id == _categoryId).name,
              onTap: () => _showCategorySheet(categories),
            ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Payment Method',
              value: _paymentMethod.name,
              onTap: _showPaymentMethodSheet,
            ),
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
                    label: _noteController.text.trim().isEmpty ? 'Add Note' : 'Edit Note',
                    onTap: _showNoteSheet,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: AnimatedButton(
          label: 'Save Transaction',
          isLoading: _isLoading,
          onPressed: _save,
          color: context.inflowColor,
        ),
      ),
    );
  }

  Future<void> _showCategorySheet(List<CategoryItem> categories) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: categories.map((cat) {
              return ListTile(
                title: Text(cat.name),
                onTap: () {
                  setState(() => _categoryId = cat.id);
                  Navigator.pop(sheetContext);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Future<void> _showPaymentMethodSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: PaymentMethod.values.map((method) {
              return ListTile(
                title: Text(method.name),
                onTap: () {
                  setState(() => _paymentMethod = method);
                  Navigator.pop(sheetContext);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Future<void> _showNoteSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(labelText: 'Note'),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              AnimatedButton(
                label: 'Done',
                onPressed: () => Navigator.pop(sheetContext),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountController.text.trim());
    final title = _titleController.text.trim();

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

    setState(() => _isLoading = true);
    final success = await ref.read(transactionControllerProvider.notifier).add(
          title: title,
          amount: amount,
          type: _type,
          categoryId: _categoryId,
          date: _date,
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          paymentMethod: _paymentMethod,
        );
    setState(() => _isLoading = false);

    if (!mounted) return;
    if (success) {
      await AppDialogManager.success(
        context,
        title: _type == TransactionType.income
            ? 'Income Added Successfully'
            : 'Expense Added Successfully',
        onConfirm: () => context.pop(),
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
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({required this.type, required this.onChanged});

  final TransactionType type;
  final ValueChanged<TransactionType> onChanged;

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
              label: 'Income',
              selected: type == TransactionType.income,
              color: context.inflowColor,
              onTap: () => onChanged(TransactionType.income),
            ),
          ),
          Expanded(
            child: _ToggleButton(
              label: 'Expense',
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
