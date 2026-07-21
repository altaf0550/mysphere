import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Text(
                    'Transactions',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _FilterChips(filter: filter, ref: ref),
            const SizedBox(height: 8),
            Expanded(
              child: txns.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (list) {
                  if (list.isEmpty) {
                    return Center(
                      child: Text(
                        'No transactions found',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: context.textSecondary,
                            ),
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final txn = list[index];
                      return TransactionTile(
                        transaction: txn,
                        onDelete: () => _confirmDelete(context, ref, txn.uuid),
                      )
                          .animate(delay: (index * 40).ms)
                          .fadeIn(duration: 250.ms);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    String uuid,
  ) async {
    final confirmed = await AppDialogManager.confirm(
      context,
      title: 'Delete Transaction?',
      message: 'This action cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (confirmed == true && context.mounted) {
      await ref.read(transactionControllerProvider.notifier).delete(uuid);
      if (context.mounted) {
        await AppDialogManager.success(
          context,
          title: 'Transaction Deleted',
        );
      }
    }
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
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _chip(context, 'All', null),
          _chip(context, 'Income', TransactionType.income),
          _chip(context, 'Expense', TransactionType.expense),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, TransactionType? type) {
    final selected = filter == type;
    final accent = switch (type) {
      null => context.inflowColor,
      TransactionType.income => context.inflowColor,
      TransactionType.expense => context.outflowColor,
      TransactionType.transfer => context.portfolioColor,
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
          ref.read(transactionFilterProvider.notifier).state = type;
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
