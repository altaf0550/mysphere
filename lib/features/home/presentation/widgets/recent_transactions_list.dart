import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';

class RecentTransactionsList extends StatelessWidget {
  const RecentTransactionsList({super.key, required this.transactions});

  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Text(
            'No transactions yet. Tap + to add one.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: transactions.asMap().entries.map((entry) {
          final txn = entry.value;
          final cat = txn.category;
          return _TransactionTile(txn: txn, cat: cat)
              .animate(delay: (entry.key * 60).ms)
              .fadeIn(duration: 300.ms)
              .slideX(begin: 0.05);
        }).toList(),
      ),
    );
  }
}

class _TransactionTile extends ConsumerWidget {
  const _TransactionTile({required this.txn, required this.cat});

  final Transaction txn;
  final CategoryItem? cat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIncome = txn.isIncome;
    final color = isIncome ? context.inflowColor : context.outflowColor;
    final money = ref.watch(currencyFormatterProvider);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/transactions/edit', extra: txn),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Color(cat?.colorHex ?? 0xFF64748B)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isIncome ? AppIcons.wallet : AppIcons.shoppingBag,
                  color: Color(cat?.colorHex ?? 0xFF64748B),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      txn.title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      AppDateUtils.relative(txn.date),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                  ],
                ),
              ),
              Text(
                money.formatSigned(txn.amount, isIncome: isIncome),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
