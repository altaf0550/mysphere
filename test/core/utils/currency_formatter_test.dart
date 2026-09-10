import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';

void main() {
  final rupees = CurrencyFormatter(
    AppCurrencies.all.firstWhere((c) => c.code == 'INR'),
  );

  group('formatTrim', () {
    test('drops the decimal point when there are no paise', () {
      expect(rupees.formatTrim(82500), '₹82,500');
      expect(rupees.formatTrim(0), '₹0');
    });

    test('keeps paise when the amount actually has them', () {
      // The whole point: this trims a meaningless suffix, it never rounds, so
      // a real balance is never misreported.
      expect(rupees.formatTrim(82500.50), '₹82,500.50');
      expect(rupees.formatTrim(0.01), '₹0.01');
      expect(rupees.formatTrim(1234.99), '₹1,234.99');
    });

    test('survives floating-point representation of whole amounts', () {
      // 0.1 + 0.2 style drift must not turn a whole amount into one with
      // phantom paise.
      expect(rupees.formatTrim(0.1 + 0.2 + 0.7), '₹1');
      expect(rupees.formatTrim(82500.000000001), '₹82,500');
    });

    test('handles negatives on both sides', () {
      expect(rupees.formatTrim(-500), '-₹500');
      expect(rupees.formatTrim(-500.25), '-₹500.25');
    });

    test('uses the Indian digit grouping', () {
      expect(rupees.formatTrim(10000000), '₹1,00,00,000');
    });
  });

  group('format', () {
    test('always shows two decimal places', () {
      expect(rupees.format(82500), '₹82,500.00');
    });

    test('compacts only past a lakh', () {
      expect(rupees.format(99999, compact: true), '₹99,999.00');
      expect(rupees.format(100000, compact: true), contains('L'));
    });
  });
}
