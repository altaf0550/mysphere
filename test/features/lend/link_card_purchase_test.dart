import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/lend/domain/link_card_purchase.dart';

CreditCardActivity _purchase({
  required String uuid,
  required String cardId,
  required double amount,
  required DateTime date,
  String? linkedLendRecordId,
}) {
  return CreditCardActivity(
    uuid: uuid,
    cardId: cardId,
    type: CreditCardActivityType.purchase,
    amount: amount,
    title: 'Item',
    date: date,
    createdAt: date,
    linkedLendRecordId: linkedLendRecordId,
  );
}

void main() {
  final day = DateTime(2026, 9, 1);

  test('convert prefers the original swipe even when EMI total is higher', () {
    final original = _purchase(
      uuid: 'swipe-1',
      cardId: 'card-a',
      amount: 10000,
      date: day,
    );
    final picked = findPurchaseToLink(
      activities: [original],
      cardId: 'card-a',
      amount: 10800,
      date: day,
      preferActivityId: 'swipe-1',
    );
    expect(picked?.uuid, 'swipe-1');
  });

  test('matches an unlinked swipe on the same card, amount, and day', () {
    final match = _purchase(
      uuid: 'swipe-2',
      cardId: 'card-a',
      amount: 5000,
      date: day,
    );
    final otherDay = _purchase(
      uuid: 'swipe-3',
      cardId: 'card-a',
      amount: 5000,
      date: DateTime(2026, 8, 1),
    );
    final picked = findPurchaseToLink(
      activities: [otherDay, match],
      cardId: 'card-a',
      amount: 5000,
      date: day,
    );
    expect(picked?.uuid, 'swipe-2');
  });

  test('ignores a swipe already linked to a different record', () {
    final taken = _purchase(
      uuid: 'swipe-4',
      cardId: 'card-a',
      amount: 2000,
      date: day,
      linkedLendRecordId: 'other-emi',
    );
    expect(
      findPurchaseToLink(
        activities: [taken],
        cardId: 'card-a',
        amount: 2000,
        date: day,
      ),
      isNull,
    );
  });
}
