import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/features/home/domain/entities/dashboard_entities.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';

class BalanceCard extends ConsumerWidget {
  const BalanceCard({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visible = ref.watch(balanceVisibleProvider);
    final money = ref.watch(currencyFormatterProvider);
    final available = summary.available;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.inflowColor,
            context.inflowColor.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: context.inflowColor.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Available this month',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => ref.read(balanceVisibleProvider.notifier).state =
                    !visible,
                child: Icon(
                  visible ? AppIcons.eye : AppIcons.eyeOff,
                  color: Colors.white.withValues(alpha: 0.85),
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            visible ? money.format(available) : '••••••',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Income − spend − invest − debt − goals',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Income',
                  value: visible
                      ? money.format(summary.totalIncome)
                      : '••••••',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Outflow',
                  value: visible
                      ? money.format(summary.totalOutflow)
                      : '••••••',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Left',
                  value: visible ? money.format(available) : '••••••',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniOutflow(
                    label: 'Spend',
                    value: visible
                        ? money.format(summary.totalExpense, compact: true)
                        : '••',
                  ),
                ),
                Expanded(
                  child: _MiniOutflow(
                    label: 'Invest',
                    value: visible
                        ? money.format(summary.investmentOutflow, compact: true)
                        : '••',
                  ),
                ),
                Expanded(
                  child: _MiniOutflow(
                    label: 'Debt',
                    value: visible
                        ? money.format(summary.debtPaidThisMonth, compact: true)
                        : '••',
                  ),
                ),
                Expanded(
                  child: _MiniOutflow(
                    label: 'Goals',
                    value: visible
                        ? money.format(summary.sinkingOutflow, compact: true)
                        : '••',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1);
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
              ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _MiniOutflow extends StatelessWidget {
  const _MiniOutflow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.72),
              ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
