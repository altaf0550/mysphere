import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/features/goals/presentation/providers/sinking_fund_provider.dart';
import 'package:mysphere/features/goals/presentation/widgets/sinking_fund_card.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';

class SinkingFundsScreen extends ConsumerWidget {
  const SinkingFundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final funds = ref.watch(sinkingFundsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sinking Funds'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.close),
        ),
      ),
      body: funds.when(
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
                    Icon(AppIcons.piggyBank,
                        size: 48, color: context.textSecondary),
                    const SizedBox(height: 16),
                    Text(
                      'No sinking funds yet',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Plan ahead for insurance, festivals, EMIs, or any large future payment.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: context.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    AnimatedButton(
                      label: 'Create Fund',
                      onPressed: () => _showFundSheet(context, ref),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final fund = list[index];
              return SinkingFundCard(
                fund: fund,
                onTap: () => _showFundSheet(context, ref, fund: fund),
                onAddSavings: () => _showContributionSheet(context, ref, fund),
              ).animate(delay: (index * 40).ms).fadeIn(duration: 250.ms);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showFundSheet(context, ref),
        icon: const Icon(AppIcons.add),
        label: const Text('New Fund'),
      ),
    );
  }

  Future<void> _showFundSheet(
    BuildContext context,
    WidgetRef ref, {
    SinkingFund? fund,
  }) async {
    final isEdit = fund != null;
    final nameController = TextEditingController(text: fund?.name ?? '');
    final descriptionController =
        TextEditingController(text: fund?.description ?? '');
    final targetController = TextEditingController(
      text: fund != null ? fund.targetAmount.toStringAsFixed(0) : '',
    );
    final savedController = TextEditingController(
      text: fund != null ? fund.savedAmount.toStringAsFixed(0) : '0',
    );
    var targetDate =
        fund?.targetDate ?? DateTime.now().add(const Duration(days: 365));

    await AppDialogManager.showBottomSheet(
      context,
      title: isEdit ? 'Edit Sinking Fund' : 'New Sinking Fund',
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
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Fund Name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      hintText: 'e.g. Annual life insurance premium',
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: targetController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Target Amount',
                      prefixText: '${AppConstants.currencySymbol} ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: savedController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Saved Amount',
                      prefixText: '${AppConstants.currencySymbol} ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Target Date'),
                    subtitle: Text(AppDateUtils.full(targetDate)),
                    trailing: const Icon(AppIcons.calendar),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: targetDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2040),
                      );
                      if (picked != null) {
                        setState(() => targetDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  AnimatedButton(
                    label: isEdit ? 'Save Changes' : 'Create Fund',
                    onPressed: () async {
                      final target =
                          double.tryParse(targetController.text.trim());
                      final saved =
                          double.tryParse(savedController.text.trim()) ?? 0;
                      final description = descriptionController.text.trim();

                      if (target == null ||
                          target <= 0 ||
                          nameController.text.trim().isEmpty) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid Input',
                          message: 'Enter a valid fund name and target amount.',
                        );
                        return;
                      }
                      if (saved < 0 || saved > target) {
                        await AppDialogManager.error(
                          context,
                          title: 'Invalid Saved Amount',
                          message: 'Saved amount must be between 0 and target.',
                        );
                        return;
                      }

                      final controller =
                          ref.read(sinkingFundControllerProvider.notifier);
                      final ok = isEdit
                          ? await controller.saveFund(
                              fund.copyWith(
                                name: nameController.text.trim(),
                                description:
                                    description.isEmpty ? null : description,
                                targetAmount: target,
                                savedAmount: saved,
                                targetDate: targetDate,
                              ),
                            )
                          : await controller.add(
                              name: nameController.text,
                              description: description,
                              targetAmount: target,
                              savedAmount: saved,
                              targetDate: targetDate,
                            );

                      if (!context.mounted) return;
                      Navigator.pop(context);
                      if (ok) {
                        await AppDialogManager.success(
                          context,
                          title: isEdit ? 'Fund Updated' : 'Sinking Fund Created',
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
                          title: 'Delete Fund?',
                          message: 'This sinking fund will be removed permanently.',
                          confirmLabel: 'Delete',
                        );
                        if (confirmed != true || !context.mounted) return;

                        final ok = await ref
                            .read(sinkingFundControllerProvider.notifier)
                            .delete(fund.uuid);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        if (ok) {
                          await AppDialogManager.success(
                            context,
                            title: 'Fund Deleted',
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.outflowColor,
                        side: BorderSide(color: context.outflowColor),
                      ),
                      child: const Text('Delete Fund'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showContributionSheet(
    BuildContext context,
    WidgetRef ref,
    SinkingFund fund,
  ) async {
    final amountController = TextEditingController(
      text: fund.remaining > 0 ? fund.remaining.toStringAsFixed(0) : '',
    );

    await AppDialogManager.showBottomSheet(
      context,
      title: 'Add Savings',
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
              fund.name,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount to Add',
                prefixText: '${AppConstants.currencySymbol} ',
              ),
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              label: 'Record Savings',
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
                    .read(sinkingFundControllerProvider.notifier)
                    .recordContribution(fund, amount);
                if (!context.mounted) return;
                Navigator.pop(context);
                if (ok) {
                  await AppDialogManager.success(
                    context,
                    title: 'Savings Recorded',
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
