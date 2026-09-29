import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/utils/async_loading.dart';
import 'package:mysphere/features/coming_up/domain/coming_up_forecast.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';

/// Coming up for the month after [selectedMonthProvider].
///
/// Lend records and transactions gate the first paint. Cards, SIPs, and bill
/// payments fill in as their streams arrive and do not hold the screen.
final comingUpForecastProvider = Provider<AsyncValue<ComingUpForecast>>((ref) {
  final anchor = ref.watch(selectedMonthProvider);
  final lends = ref.watch(lendRecordsProvider);
  final txns = ref.watch(transactionsProvider);
  final cards = ref.watch(creditCardsProvider);
  final investments = ref.watch(investmentsProvider);
  final activities = ref.watch(creditCardActivitiesProvider(null));

  if (isInitialAsyncLoading(lends) || isInitialAsyncLoading(txns)) {
    return const AsyncValue.loading();
  }
  if (lends.hasError && !lends.hasValue && txns.hasError && !txns.hasValue) {
    return AsyncValue.error(lends.error!, lends.stackTrace!);
  }

  final billPaymentIds = <String>{};
  for (final activity
      in activities.valueOrNull ?? const <CreditCardActivity>[]) {
    if (activity.type != CreditCardActivityType.payment) continue;
    final id = activity.linkedTransactionUuid;
    if (id != null && id.isNotEmpty) billPaymentIds.add(id);
  }

  final sips = <ComingUpSip>[];
  for (final investment in investments.valueOrNull ?? const <Investment>[]) {
    final amount = investment.currentSipAmount;
    if (!investment.isSipLive || amount == null || amount <= 0) continue;
    sips.add(
      ComingUpSip(
        id: investment.uuid,
        name: investment.name,
        monthlyAmount: amount,
        payDay: investment.sipPayDay,
        startDate: investment.sipStartDate,
      ),
    );
  }

  return AsyncValue.data(
    buildComingUpForecast(
      ComingUpSources(
        anchorMonth: anchor,
        records: lends.valueOrNull ?? const [],
        transactions: txns.valueOrNull ?? const [],
        cardBills: [
          for (final card in cards.valueOrNull ?? const <CreditCard>[])
            ComingUpCardBill(
              id: card.uuid,
              name: card.displayName,
              dueDay: card.dueDay,
              statementDueAmount: card.statementDueAmount,
            ),
        ],
        sips: sips,
        cardBillPaymentTransactionIds: billPaymentIds,
      ),
    ),
  );
});
