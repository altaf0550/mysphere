import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/reports/domain/month_statement.dart';
import 'package:mysphere/features/reports/presentation/month_statement_controller.dart';
import 'package:mysphere/features/reports/presentation/widgets/month_scope_bar.dart';

class MonthStatementScreen extends ConsumerStatefulWidget {
  const MonthStatementScreen({super.key});

  @override
  ConsumerState<MonthStatementScreen> createState() =>
      _MonthStatementScreenState();
}

class _MonthStatementScreenState extends ConsumerState<MonthStatementScreen> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final statement = ref.watch(monthStatementProvider);
    final money = ref.watch(currencyFormatterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statement'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
        actions: [
          IconButton(
            tooltip: 'Download PDF',
            onPressed: _busy ? null : _download,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: statement.when(
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          loading: () => const AppListSkeleton(),
          error: (e, _) => AppErrorState(
            title: 'Could not load this statement',
            message: describeError(e),
            onRetry: () => ref.invalidate(monthStatementProvider),
          ),
          data: (data) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: MonthScopeBar(
                  month: month,
                  caption: 'Account statement',
                  onMonthChanged: (next) {
                    ref.read(selectedMonthProvider.notifier).state = next;
                  },
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _StatementBody(statement: data, money: money),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final month = ref.read(selectedMonthProvider);
    final result = await ref
        .read(monthStatementControllerProvider)
        .download(month, shareOrigin: origin);
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (err) => AppDialogManager.error(
        context,
        title: 'Couldn’t create statement',
        message: err.message,
      ),
      (ok) => AppDialogManager.success(
        context,
        title: 'Statement PDF ready',
        message: '${ok.fileName}\nUse the share sheet to save or send it.',
      ),
    );
  }
}

class _StatementBody extends StatelessWidget {
  const _StatementBody({required this.statement, required this.money});

  final MonthStatement statement;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd MMM yyyy');
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${date.format(statement.periodStart)}  to  ${date.format(statement.periodEnd)}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryChip(
                        label: 'Credits',
                        value: money.format(statement.totalCredit),
                        color: context.inflowColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryChip(
                        label: 'Debits',
                        value: money.format(statement.totalDebit),
                        color: context.outflowColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SummaryChip(
                        label: 'Balance',
                        value: money.format(statement.closingBalance),
                        color: statement.closingBalance >= 0
                            ? context.inflowColor
                            : context.outflowColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (statement.lines.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                'No transactions this month',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            sliver: SliverToBoxAdapter(
              child: CustomCard(
                radius: 18,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    const _PassbookHeader(),
                    for (var i = 0; i < statement.lines.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: context.borderColor),
                      _PassbookRow(line: statement.lines[i], money: money),
                    ],
                    Divider(height: 1, color: context.borderColor),
                    _TotalsRow(statement: statement, money: money),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _PassbookHeader extends StatelessWidget {
  const _PassbookHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: context.accentTint,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Text(
        'From the 1st to the last entry this month',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PassbookRow extends StatelessWidget {
  const _PassbookRow({required this.line, required this.money});

  final MonthStatementLine line;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${DateFormat('dd MMM yyyy').format(line.date)}  ·  ${line.method}',
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            line.title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _Amt(
                  label: 'Credit',
                  value: line.credit > 0 ? money.format(line.credit) : '—',
                  color: line.credit > 0
                      ? context.inflowColor
                      : context.textSecondary,
                ),
              ),
              Expanded(
                child: _Amt(
                  label: 'Debit',
                  value: line.debit > 0 ? money.format(line.debit) : '—',
                  color: line.debit > 0
                      ? context.outflowColor
                      : context.textSecondary,
                ),
              ),
              Expanded(
                child: _Amt(
                  label: 'Balance',
                  value: money.format(line.balance),
                  color: context.textPrimary,
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Amt extends StatelessWidget {
  const _Amt({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _TotalsRow extends StatelessWidget {
  const _TotalsRow({required this.statement, required this.money});

  final MonthStatement statement;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: context.accentTint,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Amt(
                  label: 'Credits',
                  value: money.format(statement.totalCredit),
                  color: context.inflowColor,
                ),
              ),
              Expanded(
                child: _Amt(
                  label: 'Debits',
                  value: money.format(statement.totalDebit),
                  color: context.outflowColor,
                ),
              ),
              Expanded(
                child: _Amt(
                  label: 'Closing',
                  value: money.format(statement.closingBalance),
                  color: context.textPrimary,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${statement.lines.length} entries this month',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: context.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
