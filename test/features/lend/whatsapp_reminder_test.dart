import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/emi_installment.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';
import 'package:mysphere/features/lend/domain/lend_reminder_message.dart';
import 'package:mysphere/features/lend/domain/whatsapp_phone.dart';

void main() {
  group('whatsAppDestinationDigits', () {
    test('treats 10-digit Indian mobiles as 91…', () {
      expect(whatsAppDestinationDigits('98765 43210'), '919876543210');
      expect(whatsAppDestinationDigits('+91 98765 43210'), '919876543210');
      expect(whatsAppDestinationDigits('09876543210'), '919876543210');
    });

    test('rejects incomplete numbers', () {
      expect(whatsAppDestinationDigits('98765'), isNull);
      expect(whatsAppDestinationDigits(''), isNull);
      expect(whatsAppDestinationDigits(null), isNull);
    });
  });

  test('storedContactPhone keeps digits only', () {
    expect(storedContactPhone('+91 98765-43210'), '919876543210');
    expect(storedContactPhone('  '), isNull);
  });

  test('usableContactPhones de-duplicates and skips empty', () {
    expect(
      usableContactPhones([
        '+91 98765 43210',
        '919876543210',
        '  ',
        '080 1234 5678',
      ]),
      ['919876543210', '08012345678'],
    );
  });

  test('reminder message includes remaining and next EMI', () {
    final record = LendRecord(
      uuid: 'r1',
      personName: 'Rahul',
      totalAmount: 10000,
      paidAmount: 4490,
      direction: LendDirection.lent,
      status: LendStatus.partial,
      date: DateTime(2026, 1, 1),
      kind: LendRecordKind.emi,
      itemName: 'Bike EMI',
      monthlyEmiAmount: 5510,
      totalInstallments: 2,
      installments: [
        EmiInstallment(
          number: 1,
          baseEmi: 4490,
          dueDate: DateTime(2026, 8, 14),
          paidAmount: 4490,
        ),
        EmiInstallment(
          number: 2,
          baseEmi: 5510,
          dueDate: DateTime(2026, 9, 14),
        ),
      ],
    );

    final message = buildLendReminderMessage(
      record,
      formatMoney: (amount) => '₹${amount.toStringAsFixed(0)}',
    );

    expect(message, contains('Hi Rahul,'));
    expect(message, contains('₹5510 is still pending'));
    expect(message, contains('For: Bike EMI'));
    expect(message, contains('Next EMI #2'));
    expect(message, contains('14 Sep 2026'));
    expect(record.canRemind, isTrue);
  });
}
