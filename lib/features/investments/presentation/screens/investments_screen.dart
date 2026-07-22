import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_colors.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/investments/presentation/widgets/investment_card.dart';

class InvestmentsScreen extends ConsumerWidget {
  const InvestmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portfolio = ref.watch(portfolioSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.close),
        ),
      ),
      body: portfolio.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (summary) {
          if (summary.investments.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.portfolio,
                        size: 48, color: context.textSecondary),
                    const SizedBox(height: 16),
                    Text(
                      'No investments tracked',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add mutual funds, stocks, or chit funds to track your portfolio.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: context.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    AnimatedButton(
                      label: 'Add Investment',
                      onPressed: () => _showInvestmentSheet(context, ref),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PortfolioHeader(summary: summary),
                const SizedBox(height: 20),
                if (summary.byType.length > 1) ...[
                  _AllocationChart(summary: summary),
                  const SizedBox(height: 24),
                ],
                Text(
                  'HOLDINGS',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 12),
                ...summary.investments.asMap().entries.map((entry) {
                  final inv = entry.value;
                  return InvestmentCard(
                    investment: inv,
                    onTap: () => _showInvestmentSheet(context, ref, investment: inv),
                    onUpdateValue: () => _showUpdateSheet(context, ref, inv),
                  ).animate(delay: (entry.key * 40).ms).fadeIn(duration: 250.ms);
                }),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showInvestmentSheet(context, ref),
        icon: const Icon(AppIcons.add),
        label: const Text('Add Investment'),
      ),
    );
  }

  Future<void> _showInvestmentSheet(
    BuildContext context,
    WidgetRef ref, {
    Investment? investment,
  }) async {
    final isEdit = investment != null;
    final nameController =
        TextEditingController(text: investment?.name ?? '');
    final investedController = TextEditingController(
      text: investment != null
          ? investment.investedAmount.toStringAsFixed(0)
          : '',
    );
    final currentController = TextEditingController(
      text: investment != null
          ? investment.currentValue.toStringAsFixed(0)
          : '',
    );
    var type = investment?.type ?? InvestmentType.mutualFund;

    await AppDialogManager.showBottomSheet(
      context,
      title: isEdit ? 'Edit Investment' : 'Add Investment',
      child: StatefulBuilder(
        builder: (context, setState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<InvestmentType>(
                  segments: InvestmentType.values
                      .map(
                        (t) => ButtonSegment(
                          value: t,
                          label: Text(investmentTypeLabel(t)),
                        ),
                      )
                      .toList(),
                  selected: {type},
                  onSelectionChanged: (s) => setState(() => type = s.first),
                  style: ButtonStyle(
                    backgroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return context.portfolioColor.withValues(alpha: 0.15);
                      }
                      return null;
                    }),
                    foregroundColor:
                        WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return context.portfolioColor;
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
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: investedController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Invested Amount',
                    prefixText: '${AppConstants.currencySymbol} ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: currentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Current Value',
                    prefixText: '${AppConstants.currencySymbol} ',
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedButton(
                  label: isEdit ? 'Save Changes' : 'Save Investment',
                  onPressed: () async {
                    final invested =
                        double.tryParse(investedController.text.trim());
                    final current =
                        double.tryParse(currentController.text.trim());
                    if (invested == null ||
                        invested <= 0 ||
                        current == null ||
                        current < 0 ||
                        nameController.text.trim().isEmpty) {
                      await AppDialogManager.error(
                        context,
                        title: 'Invalid Input',
                        message:
                            'Enter a valid name, invested amount, and current value.',
                      );
                      return;
                    }

                    final controller =
                        ref.read(investmentControllerProvider.notifier);
                    final bool ok;
                    if (isEdit) {
                      ok = await controller.saveInvestment(
                        investment.copyWith(
                          name: nameController.text.trim(),
                          type: type,
                          investedAmount: invested,
                          currentValue: current,
                          lastUpdated: DateTime.now(),
                        ),
                      );
                    } else {
                      ok = await controller.add(
                        name: nameController.text,
                        type: type,
                        investedAmount: invested,
                        currentValue: current,
                      );
                    }

                    if (!context.mounted) return;
                    Navigator.pop(context);
                    if (ok) {
                      await AppDialogManager.success(
                        context,
                        title:
                            isEdit ? 'Investment Updated' : 'Investment Added',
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
                        title: 'Delete Investment?',
                        message:
                            '“${investment.name}” will be removed permanently.',
                        confirmLabel: 'Delete',
                      );
                      if (confirmed != true || !context.mounted) return;

                      final ok = await ref
                          .read(investmentControllerProvider.notifier)
                          .delete(investment.uuid);
                      if (!context.mounted) return;
                      Navigator.pop(context);
                      if (ok) {
                        await AppDialogManager.success(
                          context,
                          title: 'Investment Deleted',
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
                    child: const Text('Delete Investment'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showUpdateSheet(
    BuildContext context,
    WidgetRef ref,
    Investment investment,
  ) async {
    final controller = TextEditingController(
      text: investment.currentValue.toStringAsFixed(0),
    );

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Update ${investment.name}',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Current Value',
                prefixText: '${AppConstants.currencySymbol} ',
              ),
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              label: 'Update',
              onPressed: () async {
                final value = double.tryParse(controller.text.trim());
                if (value == null || value < 0) {
                  await AppDialogManager.error(
                    context,
                    title: 'Invalid Value',
                  );
                  return;
                }
                final ok = await ref
                    .read(investmentControllerProvider.notifier)
                    .updateValue(investment, value);
                if (!context.mounted) return;
                Navigator.pop(context);
                if (ok) {
                  await AppDialogManager.success(
                    context,
                    title: 'Value Updated',
                  );
                } else {
                  await AppDialogManager.error(
                    context,
                    title: 'Update Failed',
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

class _PortfolioHeader extends StatelessWidget {
  const _PortfolioHeader({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context) {
    final color =
        summary.totalGainLoss >= 0 ? context.inflowColor : context.outflowColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.inflowColor,
            context.inflowColor.withValues(alpha: 0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: context.inflowColor.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Portfolio',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
          ),
          const SizedBox(height: 4),
          Text(
            CurrencyFormatter.format(summary.totalValue),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invested',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                    ),
                    Text(
                      CurrencyFormatter.format(summary.totalInvested),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gain / Loss',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                    ),
                    Text(
                      '${summary.totalGainLoss >= 0 ? '+' : ''}${CurrencyFormatter.format(summary.totalGainLoss)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: color == context.inflowColor
                                ? Colors.white
                                : const Color(0xFFFFCDD2),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08);
  }
}

class _AllocationChart extends StatelessWidget {
  const _AllocationChart({required this.summary});

  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context) {
    final entries = summary.byType.entries.toList();
    final total = summary.totalValue;

    return CustomCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Allocation',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 36,
                      sections: List.generate(entries.length, (i) {
                        final typeTotal = entries[i]
                            .value
                            .fold(0.0, (s, inv) => s + inv.currentValue);
                        return PieChartSectionData(
                          value: typeTotal,
                          color: AppColors.chartColors[
                              i % AppColors.chartColors.length],
                          radius: 24,
                          showTitle: false,
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: entries.asMap().entries.map((e) {
                      final typeTotal = e.value.value
                          .fold(0.0, (s, inv) => s + inv.currentValue);
                      final percent = total > 0 ? typeTotal / total * 100 : 0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.chartColors[
                                    e.key % AppColors.chartColors.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                investmentTypeLabel(e.value.key),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Text(
                              '${percent.toStringAsFixed(0)}%',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
