import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';

void main() {
  final now = DateTime(2026, 9, 17);

  CreditCard card({
    required String id,
    required int dueDay,
    double due = 0,
    double lastStatement = 0,
    String name = 'Card',
  }) {
    return CreditCard(
      uuid: id,
      bankName: name,
      network: CreditCardNetwork.visa,
      lastSixDigits: '123456',
      creditLimit: 100000,
      statementDay: 1,
      dueDay: dueDay,
      outstandingBalance: 10000,
      statementDueAmount: due,
      lastStatementTotal: lastStatement,
      updatedAt: now,
      createdAt: now,
    );
  }

  test('unpaid bills sort by nearest date, overdue first', () {
    final overdue = card(id: 'a', dueDay: 5, due: 8000);
    final soon = card(id: 'b', dueDay: 20, due: 3000);
    final later = card(id: 'c', dueDay: 28, due: 5000);

    final list = [later, soon, overdue]
      ..sort((a, b) => compareCreditCardsByBill(a, b, now: now));

    expect(list.map((c) => c.uuid), ['a', 'b', 'c']);
    expect(overdue.daysUntilBillDue(from: now) < 0, isTrue);
    expect(overdue.billDueDate(from: now), DateTime(2026, 9, 5));
    expect(soon.daysUntilBillDue(from: now), 3);
  });

  test('wallet order is due, then paid, then no due', () {
    final noDue = card(id: 'none', dueDay: 10);
    final paid = card(id: 'paid', dueDay: 8, lastStatement: 12000);
    final due = card(id: 'due', dueDay: 22, due: 4500, lastStatement: 4500);

    final views = buildCreditCardViews(
      cards: [noDue, paid, due],
      groups: const [],
    );

    expect(views.map((v) => v.card.uuid), ['due', 'paid', 'none']);
    expect(due.billState, CreditCardBillState.due);
    expect(paid.billState, CreditCardBillState.paid);
    expect(noDue.billState, CreditCardBillState.none);
  });
}
