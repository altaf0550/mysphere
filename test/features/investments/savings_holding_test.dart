import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/investments/data/models/investment_model.dart';
import 'package:mysphere/features/investments/domain/entities/investment.dart';

Investment _holding({
  double invested = 10000,
  double current = 10000,
  SavingsPlace place = SavingsPlace.bank,
}) {
  return Investment(
    uuid: 'po-1',
    name: 'Post Office RD',
    type: InvestmentType.savings,
    plan: InvestmentPlan.oneTime,
    investedAmount: invested,
    currentValue: current,
    lastUpdated: DateTime(2026, 9, 1),
    investedDate: DateTime(2026, 9, 1),
    savingsPlace: place,
  );
}

void main() {
  test('parseInvestmentType reads savings and ignores unknown values', () {
    expect(parseInvestmentType('savings'), InvestmentType.savings);
    expect(parseInvestmentType('nope'), InvestmentType.mutualFund);
    expect(parseSavingsPlace('cash'), SavingsPlace.cash);
    expect(parseSavingsPlace('bank'), SavingsPlace.bank);
    expect(parseSavingsPlace('vault'), isNull);
  });

  test('deposit stacks on the same pot', () {
    final first = _holding(invested: 10000, current: 10000);
    final next = first.applySavingsMovement(
      kind: SavingsMovement.deposit,
      amount: 5000,
    );
    expect(next.investedAmount, 15000);
    expect(next.currentValue, 15000);
  });

  test('withdraw lowers the saved total', () {
    final next = _holding().applySavingsMovement(
      kind: SavingsMovement.withdraw,
      amount: 1500,
    );
    expect(next.investedAmount, 8500);
    expect(next.currentValue, 8500);
  });

  test('set balance can record interest without changing saved total', () {
    final next = _holding().applySavingsMovement(
      kind: SavingsMovement.setBalance,
      amount: 10350,
    );
    expect(next.investedAmount, 10000);
    expect(next.currentValue, 10350);
  });

  test('investmentToMap persists savings place', () {
    final map = investmentToMap(
      uuid: 'po-1',
      name: 'Home cash',
      type: InvestmentType.savings,
      plan: InvestmentPlan.oneTime,
      investedAmount: 5000,
      currentValue: 5000,
      lastUpdated: DateTime(2026, 9, 1),
      savingsPlace: SavingsPlace.cash,
    );
    expect(map['type'], 'savings');
    expect(map['savingsPlace'], 'cash');
  });
}
