import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_shimmer.dart';
import 'package:mysphere/core/widgets/month_year_picker.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/home/presentation/widgets/balance_card.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/home/presentation/widgets/goals_preview.dart';
import 'package:mysphere/features/home/presentation/widgets/month_outflow_chart.dart';
import 'package:mysphere/features/home/presentation/widgets/quick_access_section.dart';
import 'package:mysphere/features/home/presentation/widgets/recent_transactions_list.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/profile/presentation/widgets/profile_avatar.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(budgetAutoSettleProvider);
    ref.watch(lendControllerProvider);
    final dashboard = ref.watch(dashboardProvider);
    final month = ref.watch(selectedMonthProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      body: SafeArea(
        child: dashboard.when(
          loading: () => _HomeLoadingSkeleton(profile: profile, month: month),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.alertCircle,
                      size: 40, color: context.outflowColor),
                  const SizedBox(height: 12),
                  Text(
                    'Couldn’t load dashboard',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    e.toString(),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.textSecondary,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.invalidate(dashboardProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (summary) => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Header(month: month, ref: ref, profile: profile),
                      const SizedBox(height: 20),
                      BalanceCard(summary: summary),
                      const SizedBox(height: 20),
                      QuickAccessSection(summary: summary),
                      if (summary.totalOutflow > 0) ...[
                        const SizedBox(height: 20),
                        MonthOutflowChart(summary: summary),
                      ],
                      const SizedBox(height: 20),
                      GoalsPreview(
                        funds: summary.sinkingFunds,
                        thisMonthSaved: summary.sinkingOutflow,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            'Recent Transactions',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => context.go('/transactions'),
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: RecentTransactionsList(
                  transactions: summary.recentTransactions,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.month,
    required this.ref,
    required this.profile,
  });

  final DateTime month;
  final WidgetRef ref;
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final name = profile.firstName.trim();
    final title = name.isEmpty ? 'Hi there' : 'Hi, $name';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => context.go('/profile'),
              child: profile.hasAvatar
                  ? ProfileAvatar(profile: profile, size: 48)
                  : Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: context.brandGradient,
                        boxShadow: [context.softShadow],
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _MonthOverviewBar(
          month: month,
          onOpenPicker: () => _pickMonth(context),
          onShift: (delta) {
            final next = DateTime(month.year, month.month + delta);
            final min = DateTime(2020);
            final max = DateTime(DateTime.now().year + 2, 12);
            if (next.isBefore(min) || next.isAfter(max)) return;
            ref.read(selectedMonthProvider.notifier).state = next;
          },
        ),
      ],
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1);
  }

  Future<void> _pickMonth(BuildContext context) async {
    final picked = await showMonthYearPicker(
      context: context,
      initialMonth: month,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null) {
      ref.read(selectedMonthProvider.notifier).state =
          DateTime(picked.year, picked.month);
    }
  }
}

class _MonthOverviewBar extends StatelessWidget {
  const _MonthOverviewBar({
    required this.month,
    required this.onOpenPicker,
    required this.onShift,
  });

  final DateTime month;
  final VoidCallback onOpenPicker;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrentMonth =
        month.year == now.year && month.month == now.month;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => onShift(-1),
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.chevron_left_rounded, color: context.textSecondary),
          ),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onOpenPicker,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      Text(
                        'Month overview',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: context.textSecondary,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppDateUtils.monthYear(month),
                            style:
                                Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: context.portfolioColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (isCurrentMonth ? 'Closes ' : 'Closed ') +
                            AppDateUtils.lastDayLabel(month),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isCurrentMonth
                                  ? context.portfolioColor
                                  : context.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: () => onShift(1),
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.chevron_right_rounded, color: context.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Static skeleton that mirrors home layout while dashboard loads.
class _HomeLoadingSkeleton extends StatelessWidget {
  const _HomeLoadingSkeleton({
    required this.profile,
    required this.month,
  });

  final UserProfile profile;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final name = profile.firstName.trim();
    final title = name.isEmpty ? 'Hi there' : 'Hi, $name';

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              profile.hasAvatar
                  ? ProfileAvatar(profile: profile, size: 48)
                  : Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: context.brandGradient,
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            AppDateUtils.monthYear(month),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 20),
          AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerBox(height: 148, radius: 24),
                const SizedBox(height: 20),
                Text(
                  'QUICK ACCESS',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                  ],
                ),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                const ShimmerListTile(),
                const SizedBox(height: 10),
                const ShimmerListTile(),
                const SizedBox(height: 10),
                const ShimmerListTile(),
                const SizedBox(height: 10),
                const ShimmerListTile(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.height,
    this.radius = 16,
  });

  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final base = context.isDark
        ? const Color(0xFF243447)
        : const Color(0xFFE8EEF5);

    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: context.borderColor.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}


