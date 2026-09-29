import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/features/credit_cards/domain/credit_utilization.dart';

void main() {
  CreditUtilizationBand? bandAt(int percent) =>
      creditUtilizationBand(percent / 100);

  test('bands follow the utilization ranges', () {
    expect(bandAt(0), CreditUtilizationBand.ideal);
    expect(bandAt(10), CreditUtilizationBand.ideal);
    expect(bandAt(15), CreditUtilizationBand.ideal);

    expect(bandAt(16), CreditUtilizationBand.good);
    expect(bandAt(30), CreditUtilizationBand.good);
    expect(bandAt(35), CreditUtilizationBand.good);

    expect(bandAt(36), CreditUtilizationBand.average);
    expect(bandAt(49), CreditUtilizationBand.average);
    expect(bandAt(55), CreditUtilizationBand.average);

    expect(bandAt(56), CreditUtilizationBand.acceptable);
    expect(bandAt(75), CreditUtilizationBand.acceptable);
    expect(bandAt(80), CreditUtilizationBand.acceptable);

    expect(bandAt(81), CreditUtilizationBand.risky);
    expect(bandAt(90), CreditUtilizationBand.risky);
    expect(bandAt(100), CreditUtilizationBand.risky);

    expect(bandAt(101), CreditUtilizationBand.danger);
    expect(creditUtilizationBand(1.5), CreditUtilizationBand.danger);
  });

  test('unusable ratios have no band', () {
    expect(creditUtilizationBand(double.nan), isNull);
    expect(creditUtilizationBand(double.infinity), isNull);
    expect(creditUtilizationBand(-0.01), isNull);
  });

  test('reminder is a short percent and band', () {
    expect(
      creditUtilizationReminder(utilization: 0.32, effectiveLimit: 100000),
      '32% · Good',
    );
    expect(
      creditUtilizationReminder(utilization: 0.08, effectiveLimit: 50000),
      '8% · Ideal',
    );
    expect(
      creditUtilizationReminder(utilization: 1.2, effectiveLimit: 10000),
      '120% · Danger',
    );
  });

  test('reminder is hidden when the limit is missing', () {
    expect(
      creditUtilizationReminder(utilization: 0, effectiveLimit: 0),
      isNull,
    );
    expect(
      creditUtilizationReminder(utilization: 0.4, effectiveLimit: -5),
      isNull,
    );
    expect(
      creditUtilizationReminder(utilization: 0.2, effectiveLimit: double.nan),
      isNull,
    );
    expect(
      creditUtilizationReminder(utilization: double.nan, effectiveLimit: 1000),
      isNull,
    );
  });
}
