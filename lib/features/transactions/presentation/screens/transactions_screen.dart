import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_chip.dart';
import 'package:mysphere/core/widgets/app_snack.dart';
import 'package:mysphere/core/widgets/app_stagger.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';
import 'package:mysphere/features/transactions/presentation/widgets/transaction_tile.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txns = ref.watch(filteredTransactionsProvider);
    final filter = ref.watch(transactionFilterProvider);

    return Scaffold(
      body: SafeArea(
        child: AppPageWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.sm,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Transactions',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Statement',
                      onPressed: () => context.push('/reports/statement'),
                      icon: Icon(
                        AppIcons.receipt,
                        color: context.portfolioColor,
                      ),
                    ),
                  ],
                ),
              ),
              AppGap.sm,
              _FilterChips(filter: filter, ref: ref),
              AppGap.xs,
              Expanded(
                child: AppAsyncView<List<Transaction>>(
                  value: txns,
                  errorTitle: 'Could not load your transactions',
                  onRetry: () => ref.invalidate(filteredTransactionsProvider),
                  isEmpty: (list) => list.isEmpty,
                  empty: AppEmptyState(
                    icon: AppIcons.transactions,
                    title: filter == null
                        ? 'No transactions yet'
                        : 'Nothing matches this filter',
                    message: filter == null
                        ? 'Record your first income or expense to see it here.'
                        : 'Try a different filter, or add a new record.',
                    actionLabel: filter == null
                        ? 'Add transaction'
                        : 'Show all',
                    actionIcon: filter == null ? AppIcons.add : null,
                    onAction: () {
                      if (filter == null) {
                        context.push('/transactions/add');
                      } else {
                        ref.read(transactionFilterProvider.notifier).state =
                            null;
                      }
                    },
                  ),
                  data: (list) => ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.scrollBottom,
                    ),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final txn = list[index];
                      return AppStagger.item(
                        index: index,
                        child: TransactionTile(
                          transaction: txn,
                          onTap: () =>
                              context.push('/transactions/edit', extra: txn),
                          onDelete: () => _confirmDelete(context, ref, txn),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Transaction txn,
  ) async {
    final confirmed = await AppDialogManager.confirm(
      context,
      title: 'Delete Transaction?',
      message: '“${txn.title}” will be removed permanently.',
      confirmLabel: 'Delete',
    );
    if (confirmed != true || !context.mounted) return false;

    final ok = await ref
        .read(transactionControllerProvider.notifier)
        .delete(txn.uuid);
    if (!context.mounted) return ok;

    // A toast rather than a second modal: the row is already gone from the
    // list, so confirming it does not need to block the screen.
    if (ok) {
      AppSnack.success(context, 'Transaction deleted');
    } else {
      AppSnack.error(context, 'Could not delete that. Please try again.');
    }
    return ok;
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.filter, required this.ref});

  final TransactionType? filter;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          _chip(context, 'All', null),
          AppGap.hXs,
          _chip(context, 'Income', TransactionType.income),
          AppGap.hXs,
          _chip(context, 'Expense', TransactionType.expense),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, TransactionType? type) {
    return AppChip(
      label: label,
      selected: filter == type,
      color: switch (type) {
        null => context.inflowColor,
        TransactionType.income => context.inflowColor,
        TransactionType.expense => context.outflowColor,
        TransactionType.transfer => context.portfolioColor,
      },
      onTap: () => ref.read(transactionFilterProvider.notifier).state = type,
    );
  }
}
