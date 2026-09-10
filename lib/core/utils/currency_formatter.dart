import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/features/settings/presentation/providers/app_settings_providers.dart';

class CurrencyFormatter {
  CurrencyFormatter(this.currency);

  final AppCurrency currency;

  late final NumberFormat _formatter = NumberFormat.currency(
    locale: currency.locale,
    symbol: currency.symbol,
    decimalDigits: 2,
  );

  late final NumberFormat _compactFormatter = NumberFormat.compactCurrency(
    locale: currency.locale,
    symbol: currency.symbol,
    decimalDigits: 0,
  );

  late final NumberFormat _wholeFormatter = NumberFormat.currency(
    locale: currency.locale,
    symbol: currency.symbol,
    decimalDigits: 0,
  );

  String format(double amount, {bool compact = false}) {
    if (compact && amount.abs() >= 100000) {
      return _compactFormatter.format(amount);
    }
    return _formatter.format(amount);
  }

  /// Drops the minor units when there are none, so summaries are not littered
  /// with `.00`. Amounts that do have paise still show them in full — this
  /// trims a meaningless suffix, it never rounds.
  String formatTrim(double amount) {
    final hasMinorUnits = (amount * 100).round() % 100 != 0;
    return hasMinorUnits
        ? _formatter.format(amount)
        : _wholeFormatter.format(amount);
  }

  String formatSigned(double amount, {bool isIncome = false}) {
    final prefix = isIncome ? '+' : '-';
    return '$prefix${format(amount.abs())}';
  }
}

final currencyFormatterProvider = Provider<CurrencyFormatter>((ref) {
  final currency = ref.watch(selectedCurrencyProvider);
  return CurrencyFormatter(currency);
});

final currencySymbolProvider = Provider<String>((ref) {
  return ref.watch(selectedCurrencyProvider).symbol;
});
