import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/budgets/domain/entities/category_budget.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.invalidate(budgetAutoSettleProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep rollover automatic app-wide (spare → savings when month advances).
    ref.watch(budgetAutoSettleProvider);

    final month = ref.watch(selectedMonthProvider);
    ref.listen<DateTime>(selectedMonthProvider, (_, next) {
      ref.invalidate(budgetAutoSettleProvider);
    });
    final view = ref.watch(monthBudgetViewProvider);
    final money = ref.watch(currencyFormatterProvider);
    final symbol = ref.watch(currencySymbolProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary Budgets'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
        actions: [
          if (view.valueOrNull?.hasAllocation == true)
            TextButton(
              onPressed: () =>
                  showAllocateSalarySheet(context, ref, isEdit: true),
              child: const Text('Edit'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: view.when(
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          loading: () => const AppListSkeleton(),
          error: (e, _) => AppErrorState(
            title: 'Could not load your budgets',
            message: describeError(e),
            onRetry: () => ref.invalidate(monthBudgetViewProvider),
          ),
          data: (data) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.scrollBottom,
              ),
              children: [
                _MonthSwitcher(month: month),
                const SizedBox(height: 12),
                Text(
                  'Split salary into categories. Unused category money becomes savings only when the month ends. Until then savings stays from past months only.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
                ),
                const SizedBox(height: 16),
                _SummaryGrid(data: data, money: money),
                const SizedBox(height: 16),
                if (!data.hasAllocation)
                  CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Set this month’s plan',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data.savings.balance > 0
                              ? 'You have ${money.format(data.savings.balance)} savings carried from earlier unused budgets.'
                              : 'Enter salary, then assign amounts to Food, Housing, etc.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        AnimatedButton(
                          label: 'Allocate salary',
                          onPressed: () =>
                              showAllocateSalarySheet(context, ref),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          data.isClosed
                              ? 'Settled for next month'
                              : 'Category envelopes',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            showAllocateSalarySheet(context, ref, isEdit: true),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit plan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...data.categories.map(
                    (c) => _BudgetCategoryCard(
                      item: c,
                      money: money,
                      currencySymbol: symbol,
                      canEdit: true,
                      onEdit: () => _editCategory(
                        context,
                        ref,
                        item: c,
                        currencySymbol: symbol,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CustomCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.isClosed
                              ? 'Savings update (automatic)'
                              : 'Next month automatic roll',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data.isClosed
                              ? 'This past month already moved unused budget into savings.'
                              : 'Savings stays 0 for a fresh month. When this month ends, unused budgets move to savings automatically.',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: context.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        _kv(
                          context,
                          'Unused budgets → savings',
                          money.format(
                            data.isClosed
                                ? (data.period?.spareToSavings ?? 0)
                                : data.projectedSpare,
                          ),
                          context.inflowColor,
                        ),
                        _kv(
                          context,
                          'Overspend ← savings',
                          money.format(
                            data.isClosed
                                ? (data.period?.overspendFromSavings ?? 0)
                                : data.projectedCoveredFromSavings,
                          ),
                          context.warningColor,
                        ),
                        if (!data.isClosed &&
                            data.projectedUncoveredOverspend > 0)
                          _kv(
                            context,
                            'Still uncovered',
                            money.format(data.projectedUncoveredOverspend),
                            context.outflowColor,
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAllocateSalarySheet(
          context,
          ref,
          isEdit: view.valueOrNull?.hasAllocation == true,
        ),
        icon: Icon(
          view.valueOrNull?.hasAllocation == true
              ? Icons.edit_outlined
              : AppIcons.add,
        ),
        label: Text(
          view.valueOrNull?.hasAllocation == true
              ? 'Edit plan'
              : 'Allocate salary',
        ),
      ),
    );
  }

  Widget _kv(BuildContext context, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editCategory(
    BuildContext context,
    WidgetRef ref, {
    required CategoryDiscipline item,
    required String currencySymbol,
  }) async {
    final cat = AppCategories.findById(item.categoryId);
    final controller = TextEditingController(
      text: item.limit != null && item.limit! > 0
          ? item.limit!.toStringAsFixed(0)
          : '',
    );

    var saving = false;

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Edit ${cat?.name ?? item.categoryId}',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: AbsorbPointer(
              absorbing: saving,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Change this category’s share of this month’s salary.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: controller,
                      labelText: 'Allocated amount',
                      prefixText: '$currencySymbol ',
                      variant: AppTextFieldVariant.amount,
                      autofocus: true,
                      enabled: !saving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedButton(
                      label: saving ? 'Saving…' : 'Save',
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final amount =
                                  double.tryParse(controller.text.trim()) ?? 0;
                              setState(() => saving = true);
                              final err = await ref
                                  .read(budgetControllerProvider)
                                  .updateCategoryAllocation(
                                    month: ref.read(selectedMonthProvider),
                                    categoryId: item.categoryId,
                                    amount: amount,
                                  );
                              if (!context.mounted) return;
                              if (err != null) {
                                setState(() => saving = false);
                                await AppDialogManager.error(
                                  context,
                                  title: err,
                                );
                                return;
                              }
                              Navigator.pop(context);
                            },
                    ),
                    const SizedBox(height: 8),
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

class _MonthSwitcher extends ConsumerWidget {
  const _MonthSwitcher({required this.month});

  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        IconButton(
          onPressed: () {
            ref.read(selectedMonthProvider.notifier).state = DateTime(
              month.year,
              month.month - 1,
            );
          },
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            AppDateUtils.monthYear(month),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: () {
            ref.read(selectedMonthProvider.notifier).state = DateTime(
              month.year,
              month.month + 1,
            );
          },
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.data, required this.money});

  final MonthBudgetView data;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: 'Salary',
                value: money.format(data.salary),
                color: context.inflowColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStat(
                label: 'Allocated',
                value: money.format(data.totalAllocated),
                color: context.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: 'Spent',
                value: money.format(data.totalSpent),
                color: context.outflowColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStat(
                label: 'Savings',
                value: money.format(data.carriedSavings),
                color: context.portfolioColor,
              ),
            ),
          ],
        ),
        if (!data.isClosed &&
            (data.leftoverThisMonth > 0 || data.unassignedSalary > 0)) ...[
          const SizedBox(height: 8),
          Text(
            data.unassignedSalary > 0
                ? 'This month leftover ${money.format(data.leftoverThisMonth + data.unassignedSalary)} moves to savings next month (not savings yet).'
                : 'Unused budgets ${money.format(data.leftoverThisMonth)} move to savings next month (not savings yet).',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
        ],
        if (!data.isClosed && data.projectedCoveredFromSavings > 0) ...[
          const SizedBox(height: 4),
          Text(
            'Overspend ${money.format(data.projectedCoveredFromSavings)} would use savings',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.warningColor),
          ),
        ],
        if (data.carriedSavings == 0 && !data.isClosed) ...[
          const SizedBox(height: 4),
          Text(
            'Savings is 0 until a past month ends and unused budget rolls over.',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCategoryCard extends StatelessWidget {
  const _BudgetCategoryCard({
    required this.item,
    required this.money,
    required this.currencySymbol,
    required this.canEdit,
    required this.onEdit,
  });

  final CategoryDiscipline item;
  final CurrencyFormatter money;
  final String currencySymbol;
  final bool canEdit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final cat = AppCategories.findById(item.categoryId);
    final color = Color(cat?.colorHex ?? 0xFF64748B);
    final statusColor = switch (item.status) {
      BudgetDisciplineStatus.over => context.outflowColor,
      BudgetDisciplineStatus.near => context.warningColor,
      BudgetDisciplineStatus.under => context.inflowColor,
      BudgetDisciplineStatus.unset => context.textSecondary,
    };
    final statusLabel = switch (item.status) {
      BudgetDisciplineStatus.over =>
        'Over by ${money.format(item.overspend)} · taking from savings',
      BudgetDisciplineStatus.near =>
        'Almost used · left ${money.format(item.spare)}',
      BudgetDisciplineStatus.under =>
        'Left ${money.format(item.spare)} → savings next month',
      BudgetDisciplineStatus.unset => 'Not allocated · tap Edit',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CustomCard(
        padding: const EdgeInsets.all(14),
        onTap: canEdit ? onEdit : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cat?.name ?? item.categoryId,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text(
                  item.limit == null
                      ? money.format(item.spent)
                      : '${money.format(item.spent)} / ${money.format(item.limit!)}',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (canEdit) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: onEdit,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
            if (item.limit != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: item.progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: color.withValues(alpha: 0.12),
                  color: statusColor,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              statusLabel,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAllocateSalarySheet(
  BuildContext context,
  WidgetRef ref, {
  bool isEdit = false,
}) async {
  final symbol = ref.read(currencySymbolProvider);
  final month = ref.read(selectedMonthProvider);
  final view = ref.read(monthBudgetViewProvider).valueOrNull;
  final templates = <String, double>{
    for (final b
        in ref.read(categoryBudgetsProvider).valueOrNull ??
            const <CategoryBudget>[])
      b.categoryId: b.monthlyLimit,
  };
  final existing = <String, double>{
    ...(view?.period?.allocations ?? templates),
  };
  final salaryPrefill =
      view?.period?.salaryAmount ??
      await ref.read(budgetControllerProvider).salaryIncomeForMonth(month);
  final savings = view?.savings.balance ?? 0;

  if (!context.mounted) return;
  await AppDialogManager.showBottomSheet(
    context,
    title: isEdit ? 'Edit salary plan' : 'Allocate salary',
    child: _AllocateSalarySheet(
      currencySymbol: symbol,
      month: month,
      initialSalary: salaryPrefill,
      initialAllocations: existing,
      savingsBalance: savings,
      isEdit: isEdit,
    ),
  );
}

class _AllocateSalarySheet extends ConsumerStatefulWidget {
  const _AllocateSalarySheet({
    required this.currencySymbol,
    required this.month,
    required this.initialSalary,
    required this.initialAllocations,
    required this.savingsBalance,
    required this.isEdit,
  });

  final String currencySymbol;
  final DateTime month;
  final double initialSalary;
  final Map<String, double> initialAllocations;
  final double savingsBalance;
  final bool isEdit;

  @override
  ConsumerState<_AllocateSalarySheet> createState() =>
      _AllocateSalarySheetState();
}

class _AllocateSalarySheetState extends ConsumerState<_AllocateSalarySheet> {
  late final TextEditingController _salaryController;
  late final Map<String, TextEditingController> _controllers;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _salaryController = TextEditingController(
      text: widget.initialSalary > 0
          ? widget.initialSalary.toStringAsFixed(0)
          : '',
    );
    _controllers = {
      for (final cat in AppCategories.expense)
        cat.id: TextEditingController(
          text: (widget.initialAllocations[cat.id] ?? 0) > 0
              ? (widget.initialAllocations[cat.id]!).toStringAsFixed(0)
              : '',
        ),
    };
  }

  @override
  void dispose() {
    _salaryController.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  double get _salary => double.tryParse(_salaryController.text.trim()) ?? 0;

  Map<String, double> get _allocations => {
    for (final e in _controllers.entries)
      e.key: double.tryParse(e.value.text.trim()) ?? 0,
  };

  double get _allocatedTotal => _allocations.values.fold(0.0, (s, v) => s + v);

  double get _toSavings {
    final left = _salary - _allocatedTotal;
    return left > 0 ? left : 0;
  }

  double get _fromSavings {
    final need = _allocatedTotal - _salary;
    return need > 0 ? need : 0;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final err = await ref
        .read(budgetControllerProvider)
        .allocateSalary(
          month: widget.month,
          salaryAmount: _salary,
          allocations: _allocations,
          saveAsDefaults: true,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      await AppDialogManager.error(context, title: err);
      return;
    }
    Navigator.pop(context);
    await AppDialogManager.success(
      context,
      title: widget.isEdit ? 'Plan updated' : 'Salary allocated',
      message: _toSavings > 0
          ? 'Unassigned salary stays in this month and moves to savings only when the month ends.'
          : 'Categories are ready. Expenses will use these envelopes.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final money = ref.watch(currencyFormatterProvider);
    final overAllocated = _fromSavings > 0.009;
    final canSave =
        _salary > 0 && _allocatedTotal > 0 && !overAllocated && !_saving;

    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Split this month’s salary into categories. Unused amounts become savings only after the month ends — not right away.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              if (widget.savingsBalance > 0) ...[
                const SizedBox(height: 10),
                Text(
                  'Carried savings: ${money.format(widget.savingsBalance)}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.portfolioColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              AppTextField(
                controller: _salaryController,
                labelText: 'Salary this month',
                prefixText: '${widget.currencySymbol} ',
                variant: AppTextFieldVariant.amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              ...AppCategories.expense.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppTextField(
                    controller: _controllers[cat.id],
                    labelText: cat.name,
                    prefixText: '${widget.currencySymbol} ',
                    variant: AppTextFieldVariant.amount,
                    dense: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    onChanged: (_) => setState(() {}),
                  ),
                );
              }),
              Text(
                overAllocated
                    ? 'Over by ${money.format(_fromSavings)} — reduce categories or raise salary'
                    : _toSavings > 0
                    ? 'Unassigned this month: ${money.format(_toSavings)} (→ savings next month)'
                    : 'Fully allocated',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: overAllocated
                      ? context.outflowColor
                      : context.inflowColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              AnimatedButton(
                label: _saving
                    ? 'Saving…'
                    : widget.isEdit
                    ? 'Save changes'
                    : 'Save allocation',
                isLoading: _saving,
                onPressed: canSave ? _save : null,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
