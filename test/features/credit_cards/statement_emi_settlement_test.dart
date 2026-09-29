import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/credit_cards/domain/statement_emi_settlement.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

void main() {
  final paidOn = DateTime(2026, 10, 5);

  test('statement payment settles EMI numbers in that billed cycle', () {
    final settlement = settleStatementEmis(
      statementDay: 18,
      dueDay: 5,
      paidOn: paidOn,
      paymentAmount: 50000,
      installments: [
        _slice('card-emi', 2, DateTime(2026, 8, 10), 8000),
        _slice('card-emi', 3, DateTime(2026, 9, 10), 8000),
        _slice('card-emi', 4, DateTime(2026, 11, 5), 8000),
      ],
    );

    expect(settlement.cycle.start, DateTime(2026, 8, 19));
    expect(settlement.cycle.end, DateTime(2026, 10, 5));
    expect(settlement.numbersFor('card-emi'), [3]);
    expect(settlement.ownEmiAmount, 8000);
    expect(settlement.passThroughAmount, 0);
    expect(settlement.salaryAmount, 50000);
  });

  test('pass-through slice is excluded from salary', () {
    final settlement = settleStatementEmis(
      statementDay: 18,
      dueDay: 5,
      paidOn: paidOn,
      paymentAmount: 50000,
      installments: [
        _slice('own', 1, DateTime(2026, 9, 8), 8000),
        _slice('tv', 2, DateTime(2026, 9, 12), 37194, passThrough: true),
      ],
    );

    expect(settlement.numbersFor('own'), [1]);
    expect(settlement.numbersFor('tv'), [2]);
    expect(settlement.passThroughAmount, 37194);
    expect(settlement.ownEmiAmount, 8000);
    expect(settlement.salaryAmount, 50000 - 37194);
  });

  test('a short payment inside the pass-through slice is not salary', () {
    final settlement = settleStatementEmis(
      statementDay: 18,
      dueDay: 5,
      paidOn: paidOn,
      paymentAmount: 10000,
      installments: [
        _slice('tv', 2, DateTime(2026, 9, 12), 37194, passThrough: true),
        _slice('own', 1, DateTime(2026, 9, 20), 8000),
      ],
    );

    expect(settlement.numbersFor('tv'), [2]);
    expect(settlement.settled.single.amount, 10000);
    expect(settlement.numbersFor('own'), isEmpty);
    expect(settlement.salaryAmount, 0);
  });

  test('already paid installments are not settled again', () {
    final settlement = settleStatementEmis(
      statementDay: 18,
      dueDay: 5,
      paidOn: paidOn,
      paymentAmount: 20000,
      installments: [
        _slice('card-emi', 3, DateTime(2026, 9, 10), 0),
        _slice('card-emi', 5, DateTime(2026, 9, 15), 4000),
      ],
    );

    expect(settlement.numbersFor('card-emi'), [5]);
    expect(settlement.salaryAmount, 20000);
  });

  test('marking the schedule does not create a second cash movement', () {
    final borrowed = _record(
      uuid: 'tv',
      person: 'IndusInd',
      direction: LendDirection.borrowed,
      creditCardId: 'card-1',
      installments: [
        EmiInstallment(
          number: 2,
          baseEmi: 37194,
          dueDate: DateTime(2026, 9, 12),
        ),
      ],
    );
    final settlement = settleStatementEmis(
      statementDay: 18,
      dueDay: 5,
      paidOn: paidOn,
      paymentAmount: 50000,
      installments: cardStatementEmiSlices(
        cardId: 'card-1',
        records: [
          borrowed,
          _record(
            uuid: 'chand',
            person: 'Chand',
            direction: LendDirection.lent,
            linkedBorrowedRecordId: 'tv',
            installments: [
              EmiInstallment(
                number: 2,
                baseEmi: 37194,
                dueDate: DateTime(2026, 9, 12),
              ),
            ],
          ),
        ],
      ),
    );

    final updated = markCardEmisSettledByStatement(
      records: [borrowed],
      settlement: settlement,
      paidOn: paidOn,
    );

    expect(settlement.salaryAmount, 50000 - 37194);
    expect(updated, hasLength(1));
    final emi = updated.single.installments.single;
    expect(emi.isPaid, isTrue);
    expect(emi.isPassThrough, isTrue);
    expect(emi.settledWithStatement, isTrue);
    expect(emi.cashflowAmount, 0);
    expect(updated.single.paidAmount, 37194);
  });

  test('linked lent record is pass-through and not a card EMI itself', () {
    final slices = cardStatementEmiSlices(
      cardId: 'card-1',
      records: [
        _record(
          uuid: 'own',
          person: 'HDFC',
          direction: LendDirection.borrowed,
          creditCardId: 'card-1',
          installments: [
            EmiInstallment(
              number: 1,
              baseEmi: 2500,
              dueDate: DateTime(2026, 9, 10),
            ),
          ],
        ),
        _record(
          uuid: 'other-card',
          person: 'SBI',
          direction: LendDirection.borrowed,
          creditCardId: 'card-2',
          installments: [
            EmiInstallment(
              number: 1,
              baseEmi: 900,
              dueDate: DateTime(2026, 9, 10),
            ),
          ],
        ),
      ],
    );

    expect(slices, hasLength(1));
    expect(slices.single.recordId, 'own');
    expect(slices.single.passThrough, isFalse);
  });

  test('lent EMI on the same card is not a second statement slice', () {
    final slices = cardStatementEmiSlices(
      cardId: 'card-1',
      records: [
        _record(
          uuid: 'tv',
          person: 'IndusInd',
          direction: LendDirection.borrowed,
          creditCardId: 'card-1',
          installments: [
            EmiInstallment(
              number: 2,
              baseEmi: 37194,
              dueDate: DateTime(2026, 9, 12),
            ),
          ],
        ),
        _record(
          uuid: 'chand',
          person: 'Chand',
          direction: LendDirection.lent,
          creditCardId: 'card-1',
          linkedBorrowedRecordId: 'tv',
          installments: [
            EmiInstallment(
              number: 2,
              baseEmi: 37194,
              dueDate: DateTime(2026, 9, 12),
            ),
          ],
        ),
      ],
    );

    expect(slices, hasLength(1));
    expect(slices.single.recordId, 'tv');
    expect(slices.single.passThrough, isTrue);
    expect(slices.single.balance, 37194);
  });
}

CardEmiSlice _slice(
  String recordId,
  int number,
  DateTime due,
  double balance, {
  bool passThrough = false,
}) {
  return CardEmiSlice(
    recordId: recordId,
    number: number,
    dueDate: due,
    balance: balance,
    passThrough: passThrough,
  );
}

LendRecord _record({
  required String uuid,
  required String person,
  required LendDirection direction,
  required List<EmiInstallment> installments,
  String? creditCardId,
  String? linkedBorrowedRecordId,
}) {
  final total = installments.fold(0.0, (sum, emi) => sum + emi.baseEmi);
  return LendRecord(
    uuid: uuid,
    personName: person,
    totalAmount: total,
    paidAmount: 0,
    direction: direction,
    status: LendStatus.pending,
    kind: LendRecordKind.emi,
    date: DateTime(2026, 8, 12),
    installments: installments,
    creditCardId: creditCardId,
    linkedBorrowedRecordId: linkedBorrowedRecordId,
  );
}
