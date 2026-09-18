import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/core/utils/async_loading.dart';
import 'package:mysphere/core/pdf/pdf_file_share.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/audit/data/month_audit_builder.dart';
import 'package:mysphere/features/audit/data/month_audit_pdf.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';
import 'package:mysphere/features/audit/domain/month_audit.dart';
import 'package:mysphere/features/credit_cards/presentation/providers/credit_card_provider.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';

class MonthAuditShareResult {
  const MonthAuditShareResult({
    required this.fileName,
    required this.closesOn,
    required this.savedPath,
  });

  final String fileName;
  final DateTime closesOn;
  final String savedPath;
}

class MonthAuditController {
  MonthAuditController(this._ref);

  final Ref _ref;
  static const _builder = MonthAuditBuilder();
  static const _share = PdfFileShare();

  Future<Result<MonthAuditShareResult>> download(
    DateTime month, {
    Rect? shareOrigin,
  }) async {
    try {
      final summaryResult = await _ref
          .read(dashboardRepositoryProvider)
          .getSummary(month);
      final summary = summaryResult.fold((l) => throw l, (r) => r);

      final txnResult = await _ref
          .read(transactionRepositoryProvider)
          .getByMonth(month);
      final txns = txnResult.fold((l) => throw l, (r) => r);

      final lendResult = await _ref.read(lendRepositoryProvider).getAll();
      final lends = lendResult.fold((l) => throw l, (r) => r);

      final cardRepo = _ref.read(creditCardRepositoryProvider);
      final cardsResult = await cardRepo.getCards();
      final cards = cardsResult.fold((l) => throw l, (r) => r);
      final activities = await cardRepo.watchActivities().first;

      final currency = _ref.read(selectedCurrencyProvider);
      final money = CurrencyFormatter(currency);
      final profile = _ref.read(profileProvider);

      final audit = _builder.build(
        month: month,
        ownerName: profile.displayName.trim(),
        currencyCode: currency.code,
        summary: summary,
        transactions: txns,
        lends: lends,
        cards: cards,
        activities: activities,
      );

      final bytes = await MonthAuditPdf(
        audit: audit,
        formatMoney: money.format,
      ).build();

      final shared = await _share.saveAndShare(
        bytes: bytes,
        fileName: '${audit.fileStem}.pdf',
        folderName: 'MonthAudits',
        subject: 'My Sphere · ${_monthTitle(month)} month-end audit',
        text:
            'Month-end audit for ${_monthTitle(month)}, closing ${AppDateUtils.lastDayLabel(month)}.',
        shareOrigin: shareOrigin,
      );

      return Right(
        MonthAuditShareResult(
          fileName: shared.fileName,
          closesOn: audit.closesOn,
          savedPath: shared.savedPath,
        ),
      );
    } on Failure catch (e) {
      return Left(e);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  String _monthTitle(DateTime month) {
    const names = [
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
    return '${names[month.month - 1]} ${month.year}';
  }
}

final monthAuditControllerProvider = Provider<MonthAuditController>((ref) {
  return MonthAuditController(ref);
});

final monthAuditProvider = Provider<AsyncValue<MonthAudit>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final dashboard = ref.watch(dashboardProvider);
  final txns = ref.watch(transactionsProvider);
  final lends = ref.watch(lendRecordsProvider);
  final cards = ref.watch(creditCardsProvider);
  final activities = ref.watch(creditCardActivitiesProvider(null));
  final currency = ref.watch(selectedCurrencyProvider);
  final profile = ref.watch(profileProvider);
  const builder = MonthAuditBuilder();

  if (isInitialAsyncLoading(dashboard) ||
      isInitialAsyncLoading(txns) ||
      isInitialAsyncLoading(lends) ||
      isInitialAsyncLoading(cards) ||
      isInitialAsyncLoading(activities)) {
    return const AsyncValue.loading();
  }

  Object? error;
  StackTrace? stack;
  void takeError(AsyncValue<dynamic> value) {
    if (value.hasError && error == null) {
      error = value.error;
      stack = value.stackTrace;
    }
  }

  takeError(dashboard);
  takeError(txns);
  takeError(lends);
  takeError(cards);
  takeError(activities);
  if (error != null) {
    return AsyncValue.error(error!, stack ?? StackTrace.empty);
  }

  return AsyncValue.data(
    builder.build(
      month: month,
      ownerName: profile.displayName.trim(),
      currencyCode: currency.code,
      summary: dashboard.requireValue,
      transactions: txns.requireValue,
      lends: lends.requireValue,
      cards: cards.requireValue,
      activities: activities.requireValue,
    ),
  );
});
