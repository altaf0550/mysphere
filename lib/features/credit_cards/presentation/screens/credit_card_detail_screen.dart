import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/constants/labels.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_async_view.dart';
import 'package:mysphere/core/widgets/app_card.dart';
import 'package:mysphere/core/widgets/app_section_header.dart';
import 'package:mysphere/core/widgets/app_shimmer.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/credit_cards/domain/card_linked_lend.dart';
import 'package:mysphere/features/credit_cards/domain/credit_utilization.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/domain/statement_emi_settlement.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/credit_cards/presentation/screens/credit_cards_screen.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_plastic.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/lend/presentation/widgets/emi_setup_section.dart';

class CreditCardDetailScreen extends ConsumerWidget {
  const CreditCardDetailScreen({super.key, required this.cardId});

  final String cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(creditCardsOverviewProvider);
    final activities = ref.watch(creditCardActivitiesProvider(cardId));
    ref.watch(lendControllerProvider);
    final lendRecords = ref.watch(lendRecordsProvider).valueOrNull ?? const [];
    final money = ref.watch(currencyFormatterProvider);
    final symbol = ref.watch(currencySymbolProvider);

    return overview.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      loading: () => const Scaffold(body: AppListSkeleton()),
      error: (e, _) => Scaffold(
        body: AppErrorState(
          title: 'Could not load this card',
          message: describeError(e),
          onRetry: () => ref.invalidate(creditCardsOverviewProvider),
        ),
      ),
      data: (data) {
        CreditCardView? view;
        for (final v in data.views) {
          if (v.card.uuid == cardId) {
            view = v;
            break;
          }
        }
        if (view == null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(AppIcons.back),
              ),
            ),
            body: const Center(child: Text('Card not found')),
          );
        }

        final card = view.card;
        final linkedRecords = linkedRowsForCard(lendRecords, card.uuid);
        return Scaffold(
          appBar: AppBar(
            title: Text(card.displayName),
            leading: IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(AppIcons.back),
            ),
            actions: [
              IconButton(
                tooltip: 'Edit',
                onPressed: () => showCreditCardSheet(
                  context,
                  ref,
                  currencySymbol: symbol,
                  existing: card,
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _deleteCard(context, ref, card),
                icon: Icon(AppIcons.trash, color: context.outflowColor),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.scrollBottom + AppSpacing.lg,
            ),
            children: [
              CreditCardPlastic(
                view: view,
                money: money,
                // Same tag as the list, so tapping a card flies it here
                // instead of cutting to a new screen.
                heroTag: creditCardHeroTag(card.uuid),
                // The figures are spelled out below, so the face stays clean.
                showStats: false,
              ),
              AppGap.lg,
              _StatementCard(
                view: view,
                money: money,
                onUpdateDue: () => _editDue(context, ref, card, symbol),
              ),
              AppGap.lg,
              _SummaryCard(
                view: view,
                money: money,
                onFixOutstanding: () =>
                    _editOutstanding(context, ref, card, symbol),
              ),
              AppGap.xl,
              _ActionGrid(
                hasBillDue: card.hasBillDue,
                onPayBill: () => _showActivitySheet(
                  context,
                  ref,
                  card: card,
                  type: CreditCardActivityType.payment,
                  symbol: symbol,
                ),
                onPurchase: () => _showActivitySheet(
                  context,
                  ref,
                  card: card,
                  type: CreditCardActivityType.purchase,
                  symbol: symbol,
                ),
                onCashDraw: () => _showActivitySheet(
                  context,
                  ref,
                  card: card,
                  type: CreditCardActivityType.cashDraw,
                  symbol: symbol,
                ),
                onCharges: () => _showActivitySheet(
                  context,
                  ref,
                  card: card,
                  type: CreditCardActivityType.charge,
                  symbol: symbol,
                ),
              ),
              if (linkedRecords.isNotEmpty) ...[
                AppGap.xl,
                const AppSectionHeader(title: 'Linked on this card'),
                AppGap.sm,
                ...linkedRecords.map(
                  (row) => _LinkedLendTile(
                    row: row,
                    money: money,
                    onTap: () {
                      final record = row.record;
                      if (record.isEmi) {
                        context.push('/lend/emi/${record.uuid}');
                      } else {
                        context.push('/lend');
                      }
                    },
                  ),
                ),
              ],
              AppGap.xl,
              const AppSectionHeader(title: 'Activity'),
              AppGap.sm,
              activities.when(
                skipLoadingOnReload: true,
                skipLoadingOnRefresh: true,
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: ShimmerListTile(),
                ),
                error: (e, _) => AppErrorState(
                  title: 'Could not load activity',
                  message: describeError(e),
                  compact: true,
                  onRetry: () =>
                      ref.invalidate(creditCardActivitiesProvider(cardId)),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return AppCard(
                      elevation: AppCardElevation.flat,
                      child: Text(
                        'No activity yet. Log a purchase or payment to start the cycle.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: list
                        .map(
                          (a) => _ActivityTile(
                            activity: a,
                            money: money,
                            onConvertToEmi:
                                a.type == CreditCardActivityType.purchase &&
                                    !a.isLinkedToLend
                                ? () => _showConvertToEmiSheet(
                                    context,
                                    ref,
                                    card: card,
                                    purchase: a,
                                    symbol: symbol,
                                  )
                                : null,
                            onDelete: () async {
                              final ok = await AppDialogManager.confirm(
                                context,
                                title: 'Delete activity?',
                                message: 'Outstanding will be reversed.',
                                confirmLabel: 'Delete',
                              );
                              if (ok != true) return;
                              final err = await ref
                                  .read(creditCardControllerProvider)
                                  .deleteActivity(a.uuid);
                              if (!context.mounted) return;
                              if (err != null) {
                                await AppDialogManager.error(
                                  context,
                                  title: err,
                                );
                              }
                            },
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteCard(
    BuildContext context,
    WidgetRef ref,
    CreditCard card,
  ) async {
    final ok = await AppDialogManager.confirm(
      context,
      title: 'Delete ${card.displayName}?',
      message: 'All activity for this card will be removed.',
      confirmLabel: 'Delete',
    );
    if (ok != true) return;
    final err = await ref
        .read(creditCardControllerProvider)
        .deleteCard(card.uuid);
    if (!context.mounted) return;
    if (err != null) {
      await AppDialogManager.error(context, title: err);
      return;
    }
    context.pop();
  }

  Future<void> _editDue(
    BuildContext context,
    WidgetRef ref,
    CreditCard card,
    String symbol,
  ) async {
    final controller = TextEditingController(
      text: card.statementDueAmount.toStringAsFixed(0),
    );
    var saving = false;
    await AppDialogManager.showBottomSheet(
      context,
      title: 'Update bill due',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: AbsorbPointer(
              absorbing: saving,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Amount billed on your latest statement.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: controller,
                      labelText: 'Bill / statement due',
                      prefixText: '$symbol ',
                      variant: AppTextFieldVariant.amount,
                      autofocus: true,
                      enabled: !saving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedButton(
                      label: saving ? 'Saving…' : 'Save',
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final amount =
                                  double.tryParse(controller.text.trim()) ?? 0;
                              setState(() => saving = true);
                              final err = await ref
                                  .read(creditCardControllerProvider)
                                  .updateDueAmount(card.uuid, amount);
                              if (!context.mounted) return;
                              if (err != null) {
                                setState(() => saving = false);
                                await AppDialogManager.error(
                                  context,
                                  title: err,
                                );
                                return;
                              }
                              Navigator.pop(context);
                            },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editOutstanding(
    BuildContext context,
    WidgetRef ref,
    CreditCard card,
    String symbol,
  ) async {
    final controller = TextEditingController(
      text: card.outstandingBalance.toStringAsFixed(2),
    );
    var saving = false;
    await AppDialogManager.showBottomSheet(
      context,
      title: 'Fix outstanding',
      child: StatefulBuilder(
        builder: (context, setState) {
          return PopScope(
            canPop: !saving,
            child: AbsorbPointer(
              absorbing: saving,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total owed on this card (Limit − Available).',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: controller,
                      labelText: 'Outstanding now',
                      prefixText: '$symbol ',
                      variant: AppTextFieldVariant.amount,
                      autofocus: true,
                      enabled: !saving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedButton(
                      label: saving ? 'Saving…' : 'Save',
                      isLoading: saving,
                      onPressed: saving
                          ? null
                          : () async {
                              final amount =
                                  double.tryParse(controller.text.trim()) ?? 0;
                              setState(() => saving = true);
                              final err = await ref
                                  .read(creditCardControllerProvider)
                                  .updateOutstanding(card.uuid, amount);
                              if (!context.mounted) return;
                              if (err != null) {
                                setState(() => saving = false);
                                await AppDialogManager.error(
                                  context,
                                  title: err,
                                );
                                return;
                              }
                              Navigator.pop(context);
                            },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showActivitySheet(
    BuildContext context,
    WidgetRef ref, {
    required CreditCard card,
    required CreditCardActivityType type,
    required String symbol,
  }) async {
    await AppDialogManager.showBottomSheet(
      context,
      title: creditCardActivityLabel(type),
      child: _ActivityForm(card: card, type: type, currencySymbol: symbol),
    );
  }

  Future<void> _showConvertToEmiSheet(
    BuildContext context,
    WidgetRef ref, {
    required CreditCard card,
    required CreditCardActivity purchase,
    required String symbol,
  }) async {
    await AppDialogManager.showBottomSheet(
      context,
      title: 'Convert to EMI',
      child: _ConvertPurchaseToEmiForm(
        card: card,
        purchase: purchase,
        currencySymbol: symbol,
      ),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({
    required this.hasBillDue,
    required this.onPayBill,
    required this.onPurchase,
    required this.onCashDraw,
    required this.onCharges,
  });

  final bool hasBillDue;
  final VoidCallback onPayBill;
  final VoidCallback onPurchase;
  final VoidCallback onCashDraw;
  final VoidCallback onCharges;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionTile(
                icon: Icons.south_west_rounded,
                label: 'Pay bill',
                color: context.inflowColor,
                emphasized: hasBillDue,
                onTap: onPayBill,
              ),
            ),
            AppGap.hSm,
            Expanded(
              child: _ActionTile(
                icon: Icons.shopping_bag_outlined,
                label: 'Purchase',
                color: context.outflowColor,
                onTap: onPurchase,
              ),
            ),
          ],
        ),
        AppGap.sm,
        Row(
          children: [
            Expanded(
              child: _ActionTile(
                icon: Icons.currency_exchange_rounded,
                label: 'Cash / rent',
                color: context.warningColor,
                onTap: onCashDraw,
              ),
            ),
            AppGap.hSm,
            Expanded(
              child: _ActionTile(
                icon: Icons.receipt_long_outlined,
                label: 'Charges / tax',
                color: context.outflowColor,
                onTap: onCharges,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final fillAlpha = emphasized
        ? (context.isDark ? 0.28 : 0.16)
        : (context.isDark ? 0.16 : 0.08);
    return AppCard(
      onTap: onTap,
      elevation: AppCardElevation.flat,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      color: color.withValues(alpha: fillAlpha),
      borderColor: color.withValues(alpha: emphasized ? 0.55 : 0.22),
      semanticLabel: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: color),
          AppGap.xs,
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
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

class _StatementCard extends StatelessWidget {
  const _StatementCard({
    required this.view,
    required this.money,
    required this.onUpdateDue,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final VoidCallback onUpdateDue;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final dueColor = card.isOverdue
        ? context.outflowColor
        : card.hasBillDue
        ? context.warningColor
        : card.billState == CreditCardBillState.paid
        ? context.inflowColor
        : context.textPrimary;
    final dueValue = card.hasBillDue
        ? money.format(card.statementDueAmount)
        : card.billState == CreditCardBillState.paid
        ? 'Paid'
        : 'None';
    final dateLabel = card.hasBillDue
        ? (card.isOverdue
              ? 'Overdue since'
              : card.isDueToday
              ? 'Due'
              : 'Due on')
        : 'Next due';
    final dateValue = card.hasBillDue
        ? (card.isDueToday ? 'Today' : AppDateUtils.full(card.billDueDate()))
        : AppDateUtils.full(card.nextDueDate());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: 'Statement',
          actionLabel: 'Update due',
          onAction: onUpdateDue,
        ),
        AppGap.sm,
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FactRow(
                label: 'Bill due',
                value: dueValue,
                color: dueColor,
                emphasize: card.hasBillDue,
              ),
              _FactRow(
                label: dateLabel,
                value: dateValue,
                color: card.hasBillDue ? dueColor : null,
              ),
              if (card.lastStatementTotal > 0)
                _FactRow(
                  label: 'Last statement',
                  value: money.format(card.lastStatementTotal),
                ),
              _FactRow(
                label: 'Cycle',
                value:
                    'Closes day ${card.statementDay} · Due day ${card.dueDay}',
                last: true,
              ),
              const SizedBox(height: 8),
              Text(
                'Pay bill is the cash out. Card EMIs in this cycle are included in that payment.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.view,
    required this.money,
    required this.onFixOutstanding,
  });

  final CreditCardView view;
  final CurrencyFormatter money;
  final VoidCallback onFixOutstanding;

  @override
  Widget build(BuildContext context) {
    final card = view.card;
    final util = view.utilization;
    final reminder = creditUtilizationReminder(
      utilization: util,
      effectiveLimit: view.effectiveLimit,
    );
    final meterColor = utilizationColor(util, context);
    final limitLabel = view.isShared
        ? '${money.format(view.effectiveLimit)} shared'
        : view.isShareablePending
        ? '${money.format(card.creditLimit)} · shareable'
        : money.format(card.creditLimit);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: 'Summary',
          actionLabel: 'Fix outstanding',
          onAction: onFixOutstanding,
        ),
        AppGap.sm,
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FactRow(
                label: 'Outstanding',
                value: money.format(card.outstandingBalance),
                color: context.outflowColor,
                emphasize: true,
              ),
              _FactRow(
                label: 'Available',
                value: money.format(view.available),
                color: context.inflowColor,
              ),
              _FactRow(label: 'Limit', value: limitLabel),
              if (view.isShared)
                _FactRow(
                  label: 'Pool used',
                  value: money.format(view.groupOutstanding),
                ),
              if (reminder != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: AppMeter(
                        value: util,
                        color: meterColor,
                        trackColor: context.borderColor,
                        height: 6,
                      ),
                    ),
                    AppGap.hSm,
                    Text(
                      reminder,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: meterColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    this.color,
    this.emphasize = false,
    this.last = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool emphasize;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style:
                  (emphasize
                          ? Theme.of(context).textTheme.titleMedium
                          : Theme.of(context).textTheme.titleSmall)
                      ?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedLendTile extends StatelessWidget {
  const _LinkedLendTile({
    required this.row,
    required this.money,
    required this.onTap,
  });

  final CardLinkedRow row;
  final CurrencyFormatter money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final record = row.record;
    final accent = record.isLent ? context.inflowColor : context.outflowColor;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                record.isEmi
                    ? Icons.calendar_month_outlined
                    : Icons.shopping_bag_outlined,
                color: accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    row.subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              money.format(record.remaining),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.activity,
    required this.money,
    required this.onDelete,
    this.onConvertToEmi,
  });

  final CreditCardActivity activity;
  final CurrencyFormatter money;
  final VoidCallback onDelete;
  final VoidCallback? onConvertToEmi;

  @override
  Widget build(BuildContext context) {
    final color = creditActivityColor(context, activity.type);
    final delta = activity.outstandingDelta;
    final signed = delta >= 0
        ? '+${money.format(delta)}'
        : '−${money.format(delta.abs())}';

    final kindLabel =
        activity.linkedLendRecordId != null &&
            activity.type == CreditCardActivityType.purchase
        ? (activity.title.startsWith('EMI') ? 'EMI' : 'Card purchase')
        : creditCardActivityLabel(activity.type);
    final subtitle =
        '$kindLabel · ${AppDateUtils.dayMonth(activity.date)}'
        '${activity.feeAmount > 0 ? ' · fee ${money.format(activity.feeAmount)}' : ''}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                creditActivityIcon(activity.type),
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activity.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              signed,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (onConvertToEmi != null)
              IconButton(
                tooltip: 'Convert to EMI',
                onPressed: onConvertToEmi,
                icon: Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: context.emiColor,
                ),
              ),
            IconButton(
              onPressed: onDelete,
              icon: Icon(
                AppIcons.trash,
                size: 18,
                color: context.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityForm extends ConsumerStatefulWidget {
  const _ActivityForm({
    required this.card,
    required this.type,
    required this.currencySymbol,
  });

  final CreditCard card;
  final CreditCardActivityType type;
  final String currencySymbol;

  @override
  ConsumerState<_ActivityForm> createState() => _ActivityFormState();
}

class _ActivityFormState extends ConsumerState<_ActivityForm> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _fee;
  late final TextEditingController _note;
  late DateTime _date;
  var _saving = false;
  var _logAgainstSalary = true;
  PaymentMethod _salaryPaymentMethod = PaymentMethod.upi;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(
      text: switch (widget.type) {
        CreditCardActivityType.payment => 'Bill payment',
        CreditCardActivityType.cashDraw => 'Cash / rent draw',
        CreditCardActivityType.charge => 'Charges & tax',
        CreditCardActivityType.purchase => '',
        CreditCardActivityType.adjustment => 'Adjustment',
      },
    );
    _amount = TextEditingController(
      text:
          widget.type == CreditCardActivityType.payment &&
              widget.card.statementDueAmount > 0
          ? widget.card.statementDueAmount.toStringAsFixed(0)
          : '',
    );
    _fee = TextEditingController(
      text: widget.type == CreditCardActivityType.cashDraw ? '' : '0',
    );
    _note = TextEditingController();
    _date = DateTime.now();
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _fee.dispose();
    _note.dispose();
    super.dispose();
  }

  String _paymentPreview({
    required CurrencyFormatter money,
    required double afterOutstanding,
    required double afterAvailable,
    required double payAmount,
  }) {
    final base =
        'After this → Outstanding ${money.format(afterOutstanding)} · Available ${money.format(afterAvailable)}';
    if (widget.type != CreditCardActivityType.payment) return base;

    final records = ref.read(lendRecordsProvider).valueOrNull ?? const [];
    final settlement = settleStatementEmis(
      statementDay: widget.card.statementDay,
      dueDay: widget.card.dueDay,
      paidOn: _date,
      paymentAmount: payAmount,
      installments: cardStatementEmiSlices(
        cardId: widget.card.uuid,
        records: records,
      ),
    );
    if (settlement.passThroughAmount > 0.005) {
      final salary = _logAgainstSalary
          ? money.format(settlement.salaryAmount)
          : money.format(0);
      return '$base\nSalary expense $salary. ${money.format(settlement.passThroughAmount)} is collected from someone else and covers their part of this card.';
    }
    if (settlement.ownEmiAmount > 0.005) {
      return '$base\nIncludes ${money.format(settlement.ownEmiAmount)} of card EMI. This payment marks it paid.';
    }
    return base;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final err = await ref
        .read(creditCardControllerProvider)
        .recordActivity(
          cardId: widget.card.uuid,
          type: widget.type,
          amount: double.tryParse(_amount.text.trim()) ?? 0,
          feeAmount: double.tryParse(_fee.text.trim()) ?? 0,
          title: _title.text,
          date: _date,
          note: _note.text,
          logAgainstSalary: widget.type == CreditCardActivityType.payment
              ? _logAgainstSalary
              : false,
          salaryPaymentMethod: _salaryPaymentMethod,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      await AppDialogManager.error(context, title: err);
      return;
    }
    Navigator.pop(context);
    await AppDialogManager.success(
      context,
      title: 'Logged',
      message: switch (widget.type) {
        CreditCardActivityType.payment =>
          'Outstanding updated. Card EMIs in this statement are marked paid with this bill.',
        CreditCardActivityType.cashDraw => 'Cash draw logged',
        _ => 'Saved',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final showFee =
        widget.type == CreditCardActivityType.cashDraw ||
        widget.type == CreditCardActivityType.charge;
    final money = ref.watch(currencyFormatterProvider);
    final payAmount = double.tryParse(_amount.text.trim()) ?? 0;
    final feeAmount = double.tryParse(_fee.text.trim()) ?? 0;
    final afterOutstanding = switch (widget.type) {
      CreditCardActivityType.payment =>
        (widget.card.outstandingBalance - payAmount).clamp(
          0.0,
          double.infinity,
        ),
      CreditCardActivityType.purchase ||
      CreditCardActivityType.charge ||
      CreditCardActivityType.cashDraw ||
      CreditCardActivityType.adjustment =>
        widget.card.outstandingBalance +
            payAmount +
            (widget.type == CreditCardActivityType.cashDraw ||
                    widget.type == CreditCardActivityType.charge
                ? feeAmount
                : 0),
    };
    final overview = ref.watch(creditCardsOverviewProvider).valueOrNull;
    CreditCardView? view;
    for (final v in overview?.views ?? const <CreditCardView>[]) {
      if (v.card.uuid == widget.card.uuid) {
        view = v;
        break;
      }
    }
    final groupUsed =
        (view?.groupOutstanding ?? widget.card.outstandingBalance) -
        widget.card.outstandingBalance +
        afterOutstanding;
    final limit = view?.effectiveLimit ?? widget.card.creditLimit;
    final afterAvailable = (limit - groupUsed).clamp(0.0, limit);

    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.type == CreditCardActivityType.payment) ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Log against salary'),
                  subtitle: Text(
                    'Creates a Bills expense',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                  value: _logAgainstSalary,
                  onChanged: (v) => setState(() => _logAgainstSalary = v),
                ),
                if (_logAgainstSalary) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Paid via',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children:
                        [
                          PaymentMethod.cash,
                          PaymentMethod.upi,
                          PaymentMethod.bankTransfer,
                        ].map((m) {
                          return ChoiceChip(
                            label: Text(paymentMethodLabel(m)),
                            selected: _salaryPaymentMethod == m,
                            onSelected: (_) =>
                                setState(() => _salaryPaymentMethod = m),
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              AppTextField(controller: _title, labelText: 'Title', dense: true),
              const SizedBox(height: 10),
              AppTextField(
                controller: _amount,
                labelText: widget.type == CreditCardActivityType.payment
                    ? 'Paid amount'
                    : 'Amount',
                prefixText: '${widget.currencySymbol} ',
                variant: AppTextFieldVariant.amount,
                dense: true,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onChanged: (_) => setState(() {}),
              ),
              if (showFee) ...[
                const SizedBox(height: 10),
                AppTextField(
                  controller: _fee,
                  labelText: 'Charges / tax / markup',
                  prefixText: '${widget.currencySymbol} ',
                  variant: AppTextFieldVariant.amount,
                  dense: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Text(
                  _paymentPreview(
                    money: money,
                    afterOutstanding: afterOutstanding,
                    afterAvailable: afterAvailable,
                    payAmount: payAmount,
                  ),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(AppIcons.calendar),
                title: Text(AppDateUtils.full(_date)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              AppTextField(
                controller: _note,
                labelText: 'Note (optional)',
                dense: true,
              ),
              const SizedBox(height: 16),
              AnimatedButton(
                label: _saving ? 'Saving…' : 'Save',
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConvertPurchaseToEmiForm extends ConsumerStatefulWidget {
  const _ConvertPurchaseToEmiForm({
    required this.card,
    required this.purchase,
    required this.currencySymbol,
  });

  final CreditCard card;
  final CreditCardActivity purchase;
  final String currencySymbol;

  @override
  ConsumerState<_ConvertPurchaseToEmiForm> createState() =>
      _ConvertPurchaseToEmiFormState();
}

class _ConvertPurchaseToEmiFormState
    extends ConsumerState<_ConvertPurchaseToEmiForm> {
  final _emiSetupKey = GlobalKey<EmiSetupSectionState>();
  late final TextEditingController _forPerson;
  var _boughtForSomeone = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _forPerson = TextEditingController();
  }

  @override
  void dispose() {
    _forPerson.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final setup = _emiSetupKey.currentState?.result;
    if (setup == null || !setup.isValid) {
      await AppDialogManager.error(
        context,
        title: 'Invalid EMI Setup',
        message: 'Enter the monthly EMI and number of months.',
      );
      return;
    }
    if (_boughtForSomeone && _forPerson.text.trim().isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Who is this for?',
        message: 'Enter the person who will pay you back.',
      );
      return;
    }

    setState(() => _saving = true);
    final err = await ref
        .read(lendControllerProvider.notifier)
        .convertCardPurchaseToEmi(
          purchase: widget.purchase,
          vendorName: widget.card.bankName,
          setup: setup,
          startDate:
              _emiSetupKey.currentState?.startDate ?? widget.purchase.date,
          itemName: widget.purchase.title,
          forPersonName: _boughtForSomeone ? _forPerson.text.trim() : null,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      await AppDialogManager.error(context, title: err);
      return;
    }
    Navigator.pop(context);
    await AppDialogManager.success(
      context,
      title: 'Converted to EMI',
      message: _boughtForSomeone
          ? 'The swipe stays on the card. Collect what they owe you — it covers their part of this card and does not change Available. Pay bill settles the EMI.'
          : 'The swipe stays on the card. This EMI is inside the statement. Pay bill marks it paid.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The swipe stays on this card. Outstanding does not increase again. The EMI is part of the statement, and Pay bill covers it.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 16),
          EmiSetupSection(
            key: _emiSetupKey,
            currencySymbol: widget.currencySymbol,
            startDateLabel: 'EMI start',
            initial: EmiSetupInitial(
              totalAmount: widget.purchase.amount,
              startDate: widget.purchase.date,
            ),
            onResultChanged: (_) {},
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Bought for someone else',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            subtitle: Text(
              'Collect from them. That covers their part of this card. It is not your income or a second payment.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
            value: _boughtForSomeone,
            onChanged: (v) => setState(() => _boughtForSomeone = v),
          ),
          if (_boughtForSomeone) ...[
            const SizedBox(height: 8),
            AppTextField(
              controller: _forPerson,
              labelText: 'Person who owes you',
              icon: AppIcons.user,
            ),
          ],
          const SizedBox(height: 16),
          AppButton(
            label: _saving ? 'Converting…' : 'Convert to EMI',
            isLoading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
