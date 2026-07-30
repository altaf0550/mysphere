import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/widgets/app_icon_badge.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/home/presentation/widgets/balance_card.dart';
import 'package:mysphere/features/home/presentation/widgets/expense_donut_chart.dart';
import 'package:mysphere/features/home/presentation/widgets/goals_preview.dart';
import 'package:mysphere/features/home/presentation/widgets/quick_access_section.dart';
import 'package:mysphere/features/home/presentation/widgets/recent_transactions_list.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/profile/presentation/widgets/profile_avatar.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    final month = ref.watch(selectedMonthProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      body: SafeArea(
        child: dashboard.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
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
                      if (summary.categoryBreakdown.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        ExpenseDonutChart(breakdown: summary.categoryBreakdown),
                      ],
                      const SizedBox(height: 20),
                      GoalsPreview(funds: summary.sinkingFunds),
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
    final title = profile.isSetup
        ? '${_greeting()}, ${profile.firstName}'
        : 'Dashboard';

    return Row(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${_monthLabel(month)} overview',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => _pickMonth(context),
          icon: AppIconBadge(
            icon: AppIcons.chevronDown,
            size: 40,
            iconSize: 18,
            accentColor: context.portfolioColor,
          ),
        ),
      ],
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.1);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _monthLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[date.month - 1];
  }

  Future<void> _pickMonth(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: month,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      ref.read(selectedMonthProvider.notifier).state =
          DateTime(picked.year, picked.month);
    }
  }
}
