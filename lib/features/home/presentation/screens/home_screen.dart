import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_section_header.dart';
import 'package:mysphere/core/widgets/app_shimmer.dart';
import 'package:mysphere/core/widgets/app_stagger.dart';
import 'package:mysphere/core/widgets/month_year_picker.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/coming_up/presentation/widgets/coming_up_home_card.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/recurring/presentation/providers/recurring_provider.dart';
import 'package:mysphere/features/recurring/presentation/widgets/monthly_preview_home_card.dart';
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
    ref.watch(recurringAutoReconcileProvider);
    ref.watch(lendControllerProvider);
    final dashboard = ref.watch(dashboardProvider);
    final month = ref.watch(selectedMonthProvider);
    final profile = ref.watch(profileProvider);
    final recurringOn = ref.watch(moduleRecurringEnabledProvider);
    final reportsOn = ref.watch(moduleReportsEnabledProvider);
    final goalsOn = ref.watch(moduleGoalsEnabledProvider);

    return Scaffold(
      body: SafeArea(
        child: AppPageWidth(
          child: dashboard.when(
            skipLoadingOnReload: true,
            skipLoadingOnRefresh: true,
            loading: () => _HomeLoadingSkeleton(profile: profile, month: month),
            error: (e, _) => AppErrorState(
              title: 'Could not load your dashboard',
              message: describeError(e),
              onRetry: () => ref.invalidate(dashboardProvider),
            ),
            data: (summary) => CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Header(month: month, ref: ref, profile: profile),
                        AppGap.lg,
                        // Staggered so the dashboard assembles itself instead of
                        // landing as one slab of content.
                        ...AppStagger.children([
                          BalanceCard(summary: summary),
                          if (recurringOn) const MonthlyPreviewHomeCard(),
                          QuickAccessSection(summary: summary),
                          if (reportsOn) const ComingUpHomeCard(),
                          if (summary.totalOutflow > 0)
                            MonthOutflowChart(summary: summary),
                          if (goalsOn)
                            GoalsPreview(
                              funds: summary.sinkingFunds,
                              thisMonthSaved: summary.sinkingOutflow,
                            ),
                          AppSectionHeader(
                            title: 'Recent records',
                            actionLabel: 'View all',
                            onAction: () => context.go('/transactions'),
                          ),
                        ], spacing: AppSpacing.lg),
                        AppGap.xs,
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: RecentTransactionsList(
                    transactions: summary.recentTransactions,
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.scrollBottom),
                ),
              ],
            ),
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
            AppGap.hMd,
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
        AppGap.md,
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
      ref.read(selectedMonthProvider.notifier).state = DateTime(
        picked.year,
        picked.month,
      );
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
    final isCurrentMonth = month.year == now.year && month.month == now.month;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: AppRadius.brLg,
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: () => onShift(-1),
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.chevron_left_rounded,
              color: context.textSecondary,
            ),
          ),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onOpenPicker,
                borderRadius: AppRadius.brMd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: [
                      Text(
                        'Month overview',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.hair),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppDateUtils.monthYear(month),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: AppSpacing.hair),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: context.portfolioColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.hair),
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
            icon: Icon(
              Icons.chevron_right_rounded,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Static skeleton that mirrors home layout while dashboard loads.
class _HomeLoadingSkeleton extends StatelessWidget {
  const _HomeLoadingSkeleton({required this.profile, required this.month});

  final UserProfile profile;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final name = profile.firstName.trim();
    final title = name.isEmpty ? 'Hi there' : 'Hi, $name';

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.scrollBottom,
      ),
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
              AppGap.hMd,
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
          AppGap.md,
          Text(
            AppDateUtils.monthYear(month),
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: context.textSecondary),
          ),
          AppGap.lg,
          AppShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerBox(height: 148, radius: 24),
                AppGap.lg,
                Text(
                  'QUICK ACCESS',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                AppGap.sm,
                const Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                  ],
                ),
                AppGap.sm,
                const Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(child: ShimmerBox(height: 108, radius: 18)),
                  ],
                ),
                AppGap.xl,
                Text(
                  'Recent records',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                AppGap.sm,
                const ShimmerListTile(),
                AppGap.xs,
                const ShimmerListTile(),
                AppGap.xs,
                const ShimmerListTile(),
                AppGap.xs,
                const ShimmerListTile(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
