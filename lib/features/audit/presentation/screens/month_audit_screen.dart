import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/audit/domain/month_audit.dart';
import 'package:mysphere/features/audit/presentation/month_audit_controller.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/reports/presentation/widgets/month_scope_bar.dart';

class MonthAuditScreen extends ConsumerStatefulWidget {
  const MonthAuditScreen({super.key});

  @override
  ConsumerState<MonthAuditScreen> createState() => _MonthAuditScreenState();
}

class _MonthAuditScreenState extends ConsumerState<MonthAuditScreen> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final audit = ref.watch(monthAuditProvider);
    final money = ref.watch(currencyFormatterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Month-end audit'),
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
        child: audit.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Couldn’t load audit: $e',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (data) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: MonthScopeBar(
                  month: month,
                  caption: data.isClosed ? 'Closed month' : 'Live snapshot',
                  onMonthChanged: (next) {
                    ref.read(selectedMonthProvider.notifier).state = next;
                  },
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _AuditBody(audit: data, money: money)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    final month = ref.read(selectedMonthProvider);
    final result = await ref.read(monthAuditControllerProvider).download(
          month,
          shareOrigin: origin,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (err) => AppDialogManager.error(
        context,
        title: 'Couldn’t create PDF',
        message: err.message,
      ),
      (ok) => AppDialogManager.success(
        context,
        title: 'Month-end PDF ready',
        message:
            '${ok.fileName}\nCloses ${AppDateUtils.full(ok.closesOn)}. Use the share sheet to save or send it.',
      ),
    );
  }
}

class _AuditBody extends StatelessWidget {
  const _AuditBody({required this.audit, required this.money});

  final MonthAudit audit;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd MMM yyyy');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Text(
          '${date.format(audit.periodStart)}  to  ${date.format(audit.closesOn)}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.textSecondary,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SummaryChip(
                label: 'Income',
                value: money.format(audit.totalIncome),
                color: context.inflowColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryChip(
                label: 'Outflow',
                value: money.format(audit.totalOutflow),
                color: context.outflowColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryChip(
                label: 'Available',
                value: money.format(audit.available),
                color: audit.available >= 0
                    ? context.inflowColor
                    : context.outflowColor,
              ),
            ),
          ],
        ),
        if (!audit.isClosed) ...[
          const SizedBox(height: 12),
          CustomCard(
            radius: 16,
            padding: const EdgeInsets.all(14),
            color: context.warningColor.withValues(alpha: 0.08),
            child: Text(
              'Month not closed yet. This is a live snapshot. Official close is ${AppDateUtils.lastDayLabel(audit.month)}.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _SectionTitle(title: 'Cashflow'),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _KvCard(
                title: 'In',
                rows: [
                  ...audit.incomeLines,
                  MonthAuditLine(label: 'Total income', amount: audit.totalIncome),
                ],
                money: money,
                accent: context.inflowColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KvCard(
                title: 'Out',
                rows: [
                  ...audit.outflowLines,
                  MonthAuditLine(label: 'Total outflow', amount: audit.totalOutflow),
                ],
                money: money,
                accent: context.outflowColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionTitle(title: 'Split — owed to me / I owe'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SummaryChip(
                label: 'Still owed to me',
                value: money.format(audit.owedToMe),
                color: context.inflowColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SummaryChip(
                label: 'I still owe',
                value: money.format(audit.iOwe),
                color: context.warningColor,
              ),
            ),
          ],
        ),
        if (audit.owedToMeLines.isNotEmpty) ...[
          const SizedBox(height: 10),
          _LinesCard(
            title: 'Owed to me',
            lines: audit.owedToMeLines,
            money: money,
          ),
        ],
        if (audit.iOweLines.isNotEmpty) ...[
          const SizedBox(height: 10),
          _LinesCard(
            title: 'I owe',
            lines: audit.iOweLines,
            money: money,
          ),
        ],
        if (audit.settledLines.isNotEmpty) ...[
          const SizedBox(height: 10),
          _LinesCard(
            title: 'Settled this month',
            lines: audit.settledLines,
            money: money,
          ),
        ],
        const SizedBox(height: 18),
        _SectionTitle(title: 'Cards'),
        const SizedBox(height: 8),
        if (audit.cardLines.isEmpty)
          CustomCard(
            radius: 18,
            child: Text(
              'No cards on file.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
          )
        else
          _LinesCard(title: 'Outstanding', lines: audit.cardLines, money: money),
        if (audit.billPayLines.isNotEmpty) ...[
          const SizedBox(height: 10),
          _LinesCard(
            title: 'Card bills paid',
            lines: audit.billPayLines,
            money: money,
          ),
        ],
        if (audit.cashDrawLines.isNotEmpty) ...[
          const SizedBox(height: 10),
          _LinesCard(
            title: 'Cash taken from cards',
            lines: audit.cashDrawLines,
            money: money,
          ),
        ],
        const SizedBox(height: 18),
        _SectionTitle(title: 'Transactions — In and Out'),
        const SizedBox(height: 8),
        if (audit.transactions.isEmpty)
          CustomCard(
            radius: 18,
            child: Text(
              'No transactions this month.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
          )
        else
          CustomCard(
            radius: 18,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < audit.transactions.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: context.borderColor),
                  _TxnRow(txn: audit.transactions[i], money: money),
                ],
              ],
            ),
          ),
        if (audit.notes.isNotEmpty) ...[
          const SizedBox(height: 18),
          _SectionTitle(title: 'Notes'),
          const SizedBox(height: 8),
          CustomCard(
            radius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < audit.notes.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Text(
                    '•  ${audit.notes[i]}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.45,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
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
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.textSecondary,
                ),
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

class _KvCard extends StatelessWidget {
  const _KvCard({
    required this.title,
    required this.rows,
    required this.money,
    required this.accent,
  });

  final String title;
  final List<MonthAuditLine> rows;
  final CurrencyFormatter money;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rows[i].label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: i == rows.length - 1
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                    ),
                  ),
                  Text(
                    money.format(rows[i].amount),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LinesCard extends StatelessWidget {
  const _LinesCard({
    required this.title,
    required this.lines,
    required this.money,
  });

  final String title;
  final List<MonthAuditLine> lines;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 18,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) Divider(height: 1, color: context.borderColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lines[i].label,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        if (lines[i].detail != null &&
                            lines[i].detail!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              lines[i].detail!,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: context.textSecondary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    money.format(lines[i].amount),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  const _TxnRow({required this.txn, required this.money});

  final MonthAuditTxn txn;
  final CurrencyFormatter money;

  @override
  Widget build(BuildContext context) {
    final color = txn.isIncome ? context.inflowColor : context.outflowColor;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateFormat('dd MMM yyyy').format(txn.date)}  ·  ${txn.method}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  txn.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  '${txn.isIncome ? 'In' : 'Out'}  ·  ${txn.bucket}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          Text(
            money.format(txn.amount),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
