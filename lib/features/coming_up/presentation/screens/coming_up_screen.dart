import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_section_header.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/coming_up/domain/coming_up_forecast.dart';
import 'package:mysphere/features/coming_up/presentation/providers/coming_up_provider.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';

class ComingUpScreen extends ConsumerWidget {
  const ComingUpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecast = ref.watch(comingUpForecastProvider);
    final money = ref.watch(currencyFormatterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coming up'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
      ),
      body: SafeArea(
        child: forecast.when(
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          loading: () => const AppListSkeleton(),
          error: (error, _) => AppErrorState(
            title: 'Could not build this month',
            message: describeError(error),
            onRetry: () {
              ref.invalidate(lendRecordsProvider);
              ref.invalidate(transactionsProvider);
              ref.invalidate(creditCardsProvider);
            },
          ),
          data: (data) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Text(
                AppDateUtils.monthYear(data.month),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              AppGap.xxs,
              Text(
                'The month after the one on Home.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              AppGap.lg,
              _SummaryTiles(forecast: data, money: money),
              AppGap.xl,
              _LinesSection(
                title: 'You pay',
                empty: 'Nothing you owe this month',
                lines: data.youPay,
                money: money,
                color: context.outflowColor,
              ),
              AppGap.xl,
              _LinesSection(
                title: 'Comes to you',
                empty: 'Nothing coming in this month',
                lines: data.comesToYou,
                money: money,
                color: context.inflowColor,
              ),
              AppGap.xl,
              _PassThroughSection(forecast: data, money: money),
              AppGap.xl,
              _LikelySection(forecast: data, money: money),
              if (data.calendar.isNotEmpty) ...[
                AppGap.xl,
                _CalendarSection(rows: data.calendar, money: money),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.forecast, required this.money});

  final ComingUpForecast forecast;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Tile(
            label: 'You pay',
            amount: money.formatTrim(forecast.youPayTotal),
            count: forecast.youPay.length,
            color: context.outflowColor,
          ),
        ),
        AppGap.hXs,
        Expanded(
          child: _Tile(
            label: 'Comes in',
            amount: money.formatTrim(forecast.comesInTotal),
            count: forecast.comesToYou.length,
            color: context.inflowColor,
          ),
        ),
        AppGap.hXs,
        Expanded(
          child: _Tile(
            label: 'Pass-through',
            amount: money.formatTrim(forecast.passThroughTotal),
            count: forecast.passThrough.length,
            color: context.emiColor,
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.amount,
    required this.count,
    required this.color,
  });

  final String label;
  final String amount;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final noun = count == 1 ? 'item' : 'items';
    return CustomCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.hair),
          Text(
            '$count $noun',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LinesSection extends StatelessWidget {
  const _LinesSection({
    required this.title,
    required this.empty,
    required this.lines,
    required this.money,
    required this.color,
  });

  final String title;
  final String empty;
  final List<ComingUpLine> lines;
  final CurrencyFormatter money;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(title: title),
        AppGap.sm,
        if (lines.isEmpty)
          _EmptyRow(message: empty)
        else
          for (final line in lines) ...[
            _AmountRow(
              title: line.person,
              subtitle: line.item,
              meta: 'Due ${AppDateUtils.dayMonth(line.dueDate)}',
              amount: money.formatTrim(line.amount),
              color: color,
            ),
            if (line != lines.last) AppGap.sm,
          ],
      ],
    );
  }
}

class _PassThroughSection extends StatelessWidget {
  const _PassThroughSection({required this.forecast, required this.money});

  final ComingUpForecast forecast;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final rows = forecast.passThrough;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Pass-through',
          subtitle:
              'Collected and paid onward. Left out of You pay and Comes in.',
        ),
        AppGap.sm,
        if (rows.isEmpty)
          const _EmptyRow(message: 'No pass-through this month')
        else ...[
          Text(
            'Collect ${money.formatTrim(forecast.passThroughCollect)}'
            ' · Pay ${money.formatTrim(forecast.passThroughPay)}'
            ' · Net ${money.formatTrim(forecast.passThroughNet)}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
          AppGap.sm,
          for (final row in rows) ...[
            _AmountRow(
              title: '${row.collectFrom} → ${row.payTo}',
              subtitle: row.item,
              meta: _dueLabel(row),
              amount: money.formatTrim(
                row.payAmount > 0.005 ? row.payAmount : row.collectAmount,
              ),
              color: context.emiColor,
              detail:
                  'Collect ${money.formatTrim(row.collectAmount)}'
                  ' · Pay ${money.formatTrim(row.payAmount)}'
                  ' · Net ${money.formatTrim(row.net)}',
            ),
            if (row != rows.last) AppGap.sm,
          ],
        ],
      ],
    );
  }

  String _dueLabel(ComingUpPassThrough row) {
    final collect = row.collectDue;
    final pay = row.payDue;
    if (collect != null &&
        pay != null &&
        (collect.year != pay.year ||
            collect.month != pay.month ||
            collect.day != pay.day)) {
      return 'Collect ${AppDateUtils.dayMonth(collect)}'
          ' · Pay ${AppDateUtils.dayMonth(pay)}';
    }
    final due = collect ?? pay;
    if (due == null) return 'Due this month';
    return 'Due ${AppDateUtils.dayMonth(due)}';
  }
}

class _LikelySection extends StatelessWidget {
  const _LikelySection({required this.forecast, required this.money});

  final ComingUpForecast forecast;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final rows = forecast.likelyExpenses;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Likely expenses',
          subtitle: 'Based on the last 3 months',
        ),
        AppGap.sm,
        if (rows.isEmpty)
          const _EmptyRow(message: 'No repeating expenses in the last 3 months')
        else
          for (final row in rows) ...[
            _AmountRow(
              title: row.title,
              subtitle:
                  AppCategories.findById(row.categoryId)?.name ?? 'Expense',
              meta: 'Seen in ${row.monthsSeen} of the last 3 months',
              amount: money.formatTrim(row.amount),
              color: context.outflowColor,
            ),
            if (row != rows.last) AppGap.sm,
          ],
      ],
    );
  }
}

class _CalendarSection extends StatelessWidget {
  const _CalendarSection({required this.rows, required this.money});

  final List<ComingUpExtra> rows;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(title: 'Also this month'),
        AppGap.sm,
        for (final row in rows) ...[
          _AmountRow(
            title: row.title,
            subtitle: row.kind == ComingUpExtraKind.cardStatement
                ? 'Card statement'
                : 'SIP',
            meta: row.dueDay == null ? 'Monthly' : 'Due day ${row.dueDay}',
            amount: money.formatTrim(row.amount),
            color: row.kind == ComingUpExtraKind.sip
                ? context.portfolioColor
                : context.cardPurchaseColor,
          ),
          if (row != rows.last) AppGap.sm,
        ],
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.amount,
    required this.color,
    this.detail,
  });

  final String title;
  final String subtitle;
  final String meta;
  final String amount;
  final Color color;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.hair),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  meta,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    detail!,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: context.emiColor),
                  ),
                ],
              ],
            ),
          ),
          AppGap.hSm,
          Text(
            amount,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRow extends StatelessWidget {
  const _EmptyRow({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Icon(AppIcons.info, size: 18, color: context.textSecondary),
          AppGap.hSm,
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
