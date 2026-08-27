import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/audit/presentation/month_audit_controller.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/reports/presentation/month_statement_controller.dart';
import 'package:mysphere/features/reports/presentation/widgets/month_scope_bar.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  var _auditBusy = false;
  var _statementBusy = false;

  @override
  Widget build(BuildContext context) {
    final month = ref.watch(selectedMonthProvider);
    final closed = AppDateUtils.isMonthClosed(month);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'Statement and month-end audit for the month selected across the app.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            MonthScopeBar(
              month: month,
              caption: closed ? 'Closed month' : 'Live month',
              onMonthChanged: (next) {
                ref.read(selectedMonthProvider.notifier).state = next;
              },
            ),
            const SizedBox(height: 20),
            _ReportProductCard(
              icon: AppIcons.receipt,
              accent: context.inflowColor,
              kicker: 'Passbook',
              title: 'Statement',
              body:
                  'Every transaction from the 1st to the latest entry, with credit, debit, and a running balance — the same layout as a bank statement.',
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      label: 'View',
                      icon: Icons.menu_book_outlined,
                      isOutlined: true,
                      compact: true,
                      onPressed: () => context.push('/reports/statement'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnimatedButton(
                      label: _statementBusy ? 'Preparing…' : 'PDF',
                      icon: Icons.file_download_outlined,
                      compact: true,
                      isLoading: _statementBusy,
                      onPressed: _statementBusy ? null : _downloadStatement,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04),
            const SizedBox(height: 14),
            _ReportProductCard(
              icon: Icons.fact_check_outlined,
              accent: context.portfolioColor,
              kicker: 'Month close',
              title: 'Month-end audit',
              body:
                  'In, Out, spend, money paid back to you, splits, cards, and cash taken from cards. Closes on the last calendar day — ${AppDateUtils.lastDayLabel(month)}.',
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      label: 'View',
                      icon: Icons.menu_book_outlined,
                      isOutlined: true,
                      compact: true,
                      onPressed: () => context.push('/reports/audit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnimatedButton(
                      label: _auditBusy ? 'Preparing…' : 'PDF',
                      icon: Icons.file_download_outlined,
                      compact: true,
                      isLoading: _auditBusy,
                      onPressed: _auditBusy ? null : _downloadAudit,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 280.ms, delay: 60.ms).slideY(begin: 0.04),
            const SizedBox(height: 18),
            Text(
              'Statement is the ledger. Audit is the month-end summary. Both use ₹ and names as you typed them.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                    height: 1.4,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _downloadStatement() async {
    setState(() => _statementBusy = true);
    final month = ref.read(selectedMonthProvider);
    final result = await ref.read(monthStatementControllerProvider).download(
          month,
          shareOrigin: _origin(),
        );
    if (!mounted) return;
    setState(() => _statementBusy = false);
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

  Future<void> _downloadAudit() async {
    setState(() => _auditBusy = true);
    final month = ref.read(selectedMonthProvider);
    final result = await ref.read(monthAuditControllerProvider).download(
          month,
          shareOrigin: _origin(),
        );
    if (!mounted) return;
    setState(() => _auditBusy = false);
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

class _ReportProductCard extends StatelessWidget {
  const _ReportProductCard({
    required this.icon,
    required this.accent,
    required this.kicker,
    required this.title,
    required this.body,
    required this.child,
  });

  final IconData icon;
  final Color accent;
  final String kicker;
  final String title;
  final String body;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kicker.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                    ),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondary,
                  height: 1.45,
                ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
