import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/credit_cards/domain/card_linked_lend.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

void main() {
  test('lent EMI with a card id is included and pairs with the bank EMI', () {
    final rows = linkedRowsForCard([
      _emi(
        uuid: 'tv',
        person: 'IndusInd',
        direction: LendDirection.borrowed,
        creditCardId: 'card-1',
      ),
      _emi(
        uuid: 'chand',
        person: 'Chand',
        direction: LendDirection.lent,
        creditCardId: 'card-1',
        linkedBorrowedRecordId: 'tv',
        itemName: 'TV',
      ),
      _emi(
        uuid: 'other',
        person: 'SBI',
        direction: LendDirection.borrowed,
        creditCardId: 'card-2',
      ),
    ], 'card-1');

    expect(rows, hasLength(1));
    expect(rows.single.isPassThroughPair, isTrue);
    expect(rows.single.record.uuid, 'chand');
    expect(rows.single.vendor?.uuid, 'tv');
    expect(rows.single.subtitle, 'Chand owes you · you owe IndusInd');
    expect(
      postsCardPurchase(
        direction: LendDirection.lent,
        kind: LendRecordKind.emi,
        creditCardId: 'card-1',
      ),
      isFalse,
    );
  });

  test('borrowed EMI with no lent pair still shows as you owe', () {
    final rows = linkedRowsForCard([
      _emi(
        uuid: 'own',
        person: 'HDFC',
        direction: LendDirection.borrowed,
        creditCardId: 'card-1',
      ),
    ], 'card-1');

    expect(rows, hasLength(1));
    expect(rows.single.isPassThroughPair, isFalse);
    expect(rows.single.subtitle, startsWith('You owe'));
  });

  test('a card with one borrowed EMI can be preselected for lent', () {
    final records = [
      _emi(
        uuid: 'tv',
        person: 'IndusInd',
        direction: LendDirection.borrowed,
        creditCardId: 'card-1',
      ),
      _emi(
        uuid: 'bike',
        person: 'HDFC',
        direction: LendDirection.borrowed,
        creditCardId: 'card-2',
      ),
    ];

    expect(soleBorrowedEmiOnCard(cardId: 'card-1', records: records), 'tv');
    expect(
      vendorOnSameCard(cardId: 'card-1', vendorId: 'bike', records: records),
      isNull,
    );
    expect(
      vendorOnSameCard(cardId: 'card-1', vendorId: 'tv', records: records),
      'tv',
    );
    expect(
      storedCreditCardId(
        direction: LendDirection.lent,
        kind: LendRecordKind.emi,
        creditCardId: 'card-1',
      ),
      'card-1',
    );
  });

  test('card EMI pay does not create a salary delta', () {
    expect(emiPaySalaryDelta(linkedToCard: true, paidDelta: 8000), 0);
    expect(
      emiPaySalaryDelta(linkedToCard: true, paidDelta: 8000, passThrough: true),
      0,
    );
    expect(emiPaySalaryDelta(linkedToCard: false, paidDelta: 8000), 8000);
  });
}

LendRecord _emi({
  required String uuid,
  required String person,
  required LendDirection direction,
  String? creditCardId,
  String? linkedBorrowedRecordId,
  String? itemName,
}) {
  return LendRecord(
    uuid: uuid,
    personName: person,
    totalAmount: 12000,
    paidAmount: 0,
    direction: direction,
    status: LendStatus.pending,
    kind: LendRecordKind.emi,
    itemName: itemName,
    date: DateTime(2026, 8, 12),
    installments: [
      EmiInstallment(number: 1, baseEmi: 1000, dueDate: DateTime(2026, 9, 12)),
    ],
    creditCardId: creditCardId,
    linkedBorrowedRecordId: linkedBorrowedRecordId,
  );
}
