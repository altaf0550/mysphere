import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/domain/lend_list_entries.dart';

LendRecord _record({
  required String uuid,
  required String person,
  required LendDirection direction,
  String? item,
  String? linkedBorrowedRecordId,
}) {
  return LendRecord(
    uuid: uuid,
    personName: person,
    totalAmount: 37194,
    paidAmount: 0,
    direction: direction,
    status: LendStatus.pending,
    kind: LendRecordKind.emi,
    itemName: item,
    date: DateTime(2026, 9, 1),
    linkedBorrowedRecordId: linkedBorrowedRecordId,
  );
}

void main() {
  test('chand and indusind collapse to one pass-through row', () {
    final chand = _record(
      uuid: 'lent-1',
      person: 'chand',
      direction: LendDirection.lent,
      item: 'chand tv',
      linkedBorrowedRecordId: 'borrow-1',
    );
    final bank = _record(
      uuid: 'borrow-1',
      person: 'indusind',
      direction: LendDirection.borrowed,
      item: 'chand tv',
    );

    final entries = groupLinkedLendRecords([chand, bank]);
    expect(entries, hasLength(1));
    expect(entries.single.record.personName, 'chand');
    expect(entries.single.linkedVendor?.personName, 'indusind');
  });

  test('standalone records stay separate', () {
    final a = _record(uuid: 'a', person: 'Ram', direction: LendDirection.lent);
    final b = _record(
      uuid: 'b',
      person: 'Bank',
      direction: LendDirection.borrowed,
    );
    expect(groupLinkedLendRecords([a, b]), hasLength(2));
  });

  test('direction filter keeps a lone linked record as one row', () {
    final chand = _record(
      uuid: 'lent-1',
      person: 'chand',
      direction: LendDirection.lent,
      item: 'chand tv',
      linkedBorrowedRecordId: 'borrow-1',
    );
    final bank = _record(
      uuid: 'borrow-1',
      person: 'indusind',
      direction: LendDirection.borrowed,
      item: 'chand tv',
    );

    final entries = groupLinkedLendRecords([chand]);
    expect(entries, hasLength(1));
    expect(entries.single.isPassThroughPair, isFalse);
    expect(
      passThroughCaption(chand, [chand, bank]),
      'Collect · covers indusind',
    );
    expect(
      passThroughCaption(bank, [chand, bank]),
      'Covered by chand · on the card bill',
    );
  });

  test('vendor-first list still collapses to one row', () {
    final chand = _record(
      uuid: 'lent-1',
      person: 'chand',
      direction: LendDirection.lent,
      item: 'chand tv',
      linkedBorrowedRecordId: 'borrow-1',
    );
    final bank = _record(
      uuid: 'borrow-1',
      person: 'indusind',
      direction: LendDirection.borrowed,
      item: 'chand tv',
    );

    final entries = groupLinkedLendRecords([bank, chand]);
    expect(entries, hasLength(1));
    expect(entries.single.record.personName, 'chand');
    expect(entries.single.linkedVendor?.personName, 'indusind');
  });

  test('caption names the other side', () {
    final chand = _record(
      uuid: 'lent-1',
      person: 'chand',
      direction: LendDirection.lent,
      linkedBorrowedRecordId: 'borrow-1',
    );
    final bank = _record(
      uuid: 'borrow-1',
      person: 'indusind',
      direction: LendDirection.borrowed,
    );
    expect(
      passThroughCaption(chand, [chand, bank]),
      'Collect · covers indusind',
    );
    expect(
      passThroughCaption(bank, [chand, bank]),
      'Covered by chand · on the card bill',
    );
  });
}
