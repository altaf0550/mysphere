import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/budgets/presentation/providers/budget_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/home/presentation/widgets/balance_card.dart';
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
    final dashboard = ref.watch(dashboardProvider);
    final month = ref.watch(selectedMonthProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      body: SafeArea(
        child: dashboard.when(
          loading: () => const Center(child: CircularProgressIndicator()),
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
                      if (isCurrentMonth) ...[
                        const SizedBox(height: 2),
                        Text(
                          'This month',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: context.portfolioColor,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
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

Future<DateTime?> showMonthYearPicker({
  required BuildContext context,
  required DateTime initialMonth,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return AppDialogManager.showBottomSheet<DateTime>(
    context,
    title: 'Select month',
    child: _MonthYearPickerSheet(
      initialMonth: DateTime(initialMonth.year, initialMonth.month),
      firstDate: DateTime(firstDate.year, firstDate.month),
      lastDate: DateTime(lastDate.year, lastDate.month),
    ),
  );
}

class _MonthYearPickerSheet extends StatefulWidget {
  const _MonthYearPickerSheet({
    required this.initialMonth,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialMonth;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_MonthYearPickerSheet> createState() => _MonthYearPickerSheetState();
}

class _MonthYearPickerSheetState extends State<_MonthYearPickerSheet> {
  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year.clamp(
      widget.firstDate.year,
      widget.lastDate.year,
    );
  }

  bool _isMonthEnabled(int month) {
    final value = DateTime(_year, month);
    final first = DateTime(widget.firstDate.year, widget.firstDate.month);
    final last = DateTime(widget.lastDate.year, widget.lastDate.month);
    return !value.isBefore(first) && !value.isAfter(last);
  }

  @override
  Widget build(BuildContext context) {
    final canPrev = _year > widget.firstDate.year;
    final canNext = _year < widget.lastDate.year;
    final now = DateTime.now();
    final accent = context.portfolioColor;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: canPrev ? () => setState(() => _year -= 1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              IconButton(
                onPressed: canNext ? () => setState(() => _year += 1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _LegendDot(color: accent, label: 'Selected'),
              const SizedBox(width: 14),
              _LegendDot(
                color: context.inflowColor,
                label: 'Current month',
                outlined: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.7,
            ),
            itemBuilder: (context, index) {
              final month = index + 1;
              final enabled = _isMonthEnabled(month);
              final selected = widget.initialMonth.year == _year &&
                  widget.initialMonth.month == month;
              final isCurrent = now.year == _year && now.month == month;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled
                      ? () => Navigator.pop(context, DateTime(_year, month))
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.14)
                          : isCurrent
                              ? context.inflowColor.withValues(alpha: 0.08)
                              : context.surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? accent.withValues(alpha: 0.5)
                            : isCurrent
                                ? context.inflowColor.withValues(alpha: 0.55)
                                : context.borderColor,
                        width: selected || isCurrent ? 1.4 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _monthNames[index],
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: !enabled
                                        ? context.textSecondary
                                            .withValues(alpha: 0.35)
                                        : selected
                                            ? accent
                                            : isCurrent
                                                ? context.inflowColor
                                                : context.textPrimary,
                                    fontWeight: selected || isCurrent
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Now',
                            style:
                                Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: selected
                                          ? accent
                                          : context.inflowColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outlined ? color.withValues(alpha: 0.12) : color,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.textSecondary,
              ),
        ),
      ],
    );
  }
}

