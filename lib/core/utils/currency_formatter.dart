import 'package:intl/intl.dart';
import 'package:mysphere/core/constants/app_constants.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final _formatter = NumberFormat.currency(
    locale: AppConstants.locale,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 2,
  );

  static final _compactFormatter = NumberFormat.compactCurrency(
    locale: AppConstants.locale,
    symbol: AppConstants.currencySymbol,
    decimalDigits: 0,
  );

  static String format(double amount, {bool compact = false}) {
    if (compact && amount.abs() >= 100000) {
      return _compactFormatter.format(amount);
    }
    return _formatter.format(amount);
  }

  static String formatSigned(double amount, {bool isIncome = false}) {
    final prefix = isIncome ? '+' : '-';
    return '$prefix${format(amount.abs())}';
  }
}
