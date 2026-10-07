import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_sheet.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/recurring/domain/entities/recurring_template.dart';
import 'package:mysphere/features/recurring/presentation/providers/recurring_provider.dart';

/// Manage monthly income/expense templates from Settings.
class RecurringSettingsScreen extends ConsumerWidget {
  const RecurringSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templates = ref.watch(recurringTemplatesProvider);
    final money = ref.watch(currencyFormatterProvider);
    final canPop = GoRouter.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly income & bills'),
        leading: canPop
            ? IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(AppIcons.back),
              )
            : null,
      ),
      body: templates.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load monthly items.\n$e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.calendar,
                      size: 48,
                      color: context.textSecondary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No monthly items yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'When you add income or expense, turn on Monthly. '
                      'Those items show here so you can edit, pause, or remove them later.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AnimatedButton(
                      label: 'Add income',
                      onPressed: () =>
                          context.push('/transactions/add?type=income'),
                    ),
                  ],
                ),
              ),
            );
          }

          final income = list.where((t) => t.isIncome).toList();
          final expense = list.where((t) => !t.isIncome).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            children: [
              Text(
                'These repeat every month. Pause or edit anytime — '
                'a fresh month will ask you to preview and approve before they hit your records.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              CustomCard(
                radius: 20,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                onTap: () => context.push('/monthly-preview'),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: context.warningColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        AppIcons.checkCircle,
                        color: context.warningColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preview this month',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Approve or skip into your records.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: context.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (income.isNotEmpty) ...[
                _SectionLabel(title: 'Income (${income.length})'),
                CustomCard(
                  radius: 24,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      for (var i = 0; i < income.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: context.borderColor),
                        _TemplateTile(
                          template: income[i],
                          money: money,
                          onEdit: () => _openEditor(context, ref, income[i]),
                          onToggle: (active) => ref
                              .read(recurringControllerProvider.notifier)
                              .setActive(income[i], active),
                          onDelete: () => _delete(context, ref, income[i]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              if (expense.isNotEmpty) ...[
                _SectionLabel(title: 'Expenses (${expense.length})'),
                CustomCard(
                  radius: 24,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      for (var i = 0; i < expense.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: context.borderColor),
                        _TemplateTile(
                          template: expense[i],
                          money: money,
                          onEdit: () => _openEditor(context, ref, expense[i]),
                          onToggle: (active) => ref
                              .read(recurringControllerProvider.notifier)
                              .setActive(expense[i], active),
                          onDelete: () => _delete(context, ref, expense[i]),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/transactions/add?type=expense'),
        icon: const Icon(AppIcons.add),
        label: const Text('Add monthly'),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    RecurringTemplate template,
  ) async {
    final ok = await AppDialogManager.confirm(
      context,
      title: 'Remove monthly item?',
      message:
          '“${template.title}” will no longer appear when a new month opens.\n\n'
          'This does not change your balance — delete duplicate records from '
          'Records if you approved one by mistake.',
      confirmLabel: 'Remove',
    );
    if (ok != true) return;
    final deleted = await ref
        .read(recurringControllerProvider.notifier)
        .deleteTemplate(template.uuid);
    if (!context.mounted) return;
    if (!deleted) {
      await AppDialogManager.error(
        context,
        title: 'Remove failed',
        message: 'Could not remove this monthly item.',
      );
    }
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref,
    RecurringTemplate template,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditTemplateSheet(template: template),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: context.textSecondary),
      ),
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({
    required this.template,
    required this.money,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final RecurringTemplate template;
  final CurrencyFormatter money;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = template.isIncome
        ? context.inflowColor
        : context.outflowColor;

    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: template.active ? 0.12 : 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                template.isIncome ? AppIcons.trendingUp : AppIcons.trendingDown,
                color: template.active ? accent : context.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    template.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: template.active ? null : context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${template.category?.name ?? template.categoryId}'
                    ' · Day ${template.dayOfMonth}'
                    '${template.active ? '' : ' · Paused'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                  Text(
                    money.format(template.amount),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: template.active,
              onChanged: onToggle,
            ),
            IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: Icon(AppIcons.trash, color: context.outflowColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditTemplateSheet extends ConsumerStatefulWidget {
  const _EditTemplateSheet({required this.template});

  final RecurringTemplate template;

  @override
  ConsumerState<_EditTemplateSheet> createState() => _EditTemplateSheetState();
}

class _EditTemplateSheetState extends ConsumerState<_EditTemplateSheet> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _categoryId;
  late int _dayOfMonth;
  late PaymentMethod _paymentMethod;
  late SpendFrom _spendFrom;
  String? _creditCardId;
  String? _savingsHoldingId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.template;
    _title = TextEditingController(text: t.title);
    _amount = TextEditingController(
      text: t.amount == t.amount.roundToDouble()
          ? t.amount.toStringAsFixed(0)
          : t.amount.toStringAsFixed(2),
    );
    _note = TextEditingController(text: t.note ?? '');
    _categoryId = t.categoryId;
    _dayOfMonth = t.dayOfMonth;
    _paymentMethod = t.paymentMethod;
    _spendFrom = t.spendFrom;
    _creditCardId = t.creditCardId;
    _savingsHoldingId = t.savingsHoldingId;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.template.isIncome
        ? AppCategories.income
        : AppCategories.expense;
    final money = ref.watch(currencyFormatterProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Edit monthly item',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _title,
              labelText: 'Title',
              icon: Icons.edit_outlined,
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _amount,
              variant: AppTextFieldVariant.amount,
              labelText: 'Amount',
              prefixText: '${money.currency.symbol} ',
              icon: AppIcons.coins,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Category'),
              subtitle: Text(
                AppCategories.findById(_categoryId)?.name ?? _categoryId,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await showAppOptionSheet<String>(
                  context,
                  title: 'Category',
                  selected: _categoryId,
                  options: [
                    for (final c in categories)
                      AppSheetOption(value: c.id, label: c.name),
                  ],
                );
                if (picked != null) setState(() => _categoryId = picked);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Day of month'),
              subtitle: Text('Day $_dayOfMonth'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final days = List.generate(28, (i) => i + 1);
                final picked = await showAppOptionSheet<int>(
                  context,
                  title: 'Day of month',
                  selected: _dayOfMonth,
                  options: [
                    for (final d in days)
                      AppSheetOption(value: d, label: 'Day $d'),
                  ],
                );
                if (picked != null) setState(() => _dayOfMonth = picked);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Payment method'),
              subtitle: Text(paymentMethodLabel(_paymentMethod)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await showAppOptionSheet<PaymentMethod>(
                  context,
                  title: 'Payment method',
                  selected: _paymentMethod,
                  options: [
                    for (final m in PaymentMethod.values)
                      AppSheetOption(value: m, label: paymentMethodLabel(m)),
                  ],
                );
                if (picked != null) {
                  setState(() {
                    _paymentMethod = picked;
                    if (picked != PaymentMethod.card) _creditCardId = null;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            AppTextField(
              controller: _note,
              labelText: 'Note (optional)',
              icon: Icons.edit_note_outlined,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            AnimatedButton(
              label: 'Save changes',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.trim());
    final title = _title.text.trim();
    if (amount == null || amount <= 0 || title.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Check details',
        message: 'Enter a title and an amount greater than zero.',
      );
      return;
    }

    setState(() => _saving = true);
    final saved = await ref
        .read(recurringControllerProvider.notifier)
        .saveTemplate(
          uuid: widget.template.uuid,
          title: title,
          amount: amount,
          type: widget.template.type,
          categoryId: _categoryId,
          dayOfMonth: _dayOfMonth,
          note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          paymentMethod: _paymentMethod,
          creditCardId: _creditCardId,
          spendFrom: _spendFrom,
          savingsHoldingId: _savingsHoldingId,
          active: widget.template.active,
          createdAt: widget.template.createdAt,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved == null) {
      await AppDialogManager.error(
        context,
        title: 'Save failed',
        message: 'Could not update this monthly item.',
      );
      return;
    }
    Navigator.pop(context);
  }
}
