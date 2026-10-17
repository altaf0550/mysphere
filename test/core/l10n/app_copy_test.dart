import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';

void main() {
  test('AppCopy falls back to English for unknown locale', () {
    final copy = AppCopy('xx');
    expect(copy.available, 'Available');
    expect(copy.skip, 'Skip');
  });

  test('AppCopy returns Hindi for hi', () {
    final copy = AppCopy('hi');
    expect(copy.available, 'उपलब्ध');
    expect(copy.cadenceTitleOf(IncomeCadence.daily), 'रोज़');
  });

  test('IncomeCadence UX helpers', () {
    expect(IncomeCadence.daily.showsIncomeMonthlyRepeat, isFalse);
    expect(IncomeCadence.weekly.showsIncomeMonthlyRepeat, isFalse);
    expect(IncomeCadence.monthly.showsIncomeMonthlyRepeat, isTrue);
    expect(IncomeCadence.daily.balanceIncomeLabel, 'Wages');
    expect(IncomeCadence.weekly.quickAddIncomeSubtitle, 'Weekly pay');
    expect(IncomeCadence.monthly.salaryBreakdownLabel, 'Salary');
  });
}
