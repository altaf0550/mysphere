import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mysphere/core/errors/failure.dart';
import 'package:mysphere/core/pdf/pdf_file_share.dart';
import 'package:mysphere/core/providers/repository_providers.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/home/presentation/providers/home_provider.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/reports/data/month_statement_builder.dart';
import 'package:mysphere/features/reports/data/month_statement_pdf.dart';
import 'package:mysphere/features/reports/domain/month_statement.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';
import 'package:mysphere/features/transactions/presentation/providers/transaction_provider.dart';

class MonthStatementController {
  MonthStatementController(this._ref);

  final Ref _ref;
  static const _builder = MonthStatementBuilder();
  static const _share = PdfFileShare();

  Future<Result<PdfShareResult>> download(
    DateTime month, {
    Rect? shareOrigin,
  }) async {
    try {
      final txnResult = await _ref
          .read(transactionRepositoryProvider)
          .getByMonth(month);
      final txns = txnResult.fold((l) => throw l, (r) => r);
      final currency = _ref.read(selectedCurrencyProvider);
      final money = CurrencyFormatter(currency);
      final profile = _ref.read(profileProvider);

      final statement = _builder.build(
        month: month,
        ownerName: profile.displayName.trim(),
        currencyCode: currency.code,
        transactions: txns,
      );

      final bytes = await MonthStatementPdf(
        statement: statement,
        formatMoney: money.format,
      ).build();

      final shared = await _share.saveAndShare(
        bytes: bytes,
        fileName: '${statement.fileStem}.pdf',
        folderName: 'Statements',
        subject: 'My Sphere · ${_monthTitle(month)} statement',
        text:
            'Account statement for ${_monthTitle(month)}, ${AppDateUtils.full(statement.periodStart)} to ${AppDateUtils.full(statement.periodEnd)}.',
        shareOrigin: shareOrigin,
      );
      return Right(shared);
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

final monthStatementControllerProvider = Provider<MonthStatementController>((
  ref,
) {
  return MonthStatementController(ref);
});

final monthStatementProvider = Provider<AsyncValue<MonthStatement>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final txns = ref.watch(transactionsProvider);
  final currency = ref.watch(selectedCurrencyProvider);
  final profile = ref.watch(profileProvider);
  const builder = MonthStatementBuilder();
  return txns.when(
    skipLoadingOnReload: true,
    skipLoadingOnRefresh: true,
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
    data: (list) => AsyncValue.data(
      builder.build(
        month: month,
        ownerName: profile.displayName.trim(),
        currencyCode: currency.code,
        transactions: list,
      ),
    ),
  );
});
