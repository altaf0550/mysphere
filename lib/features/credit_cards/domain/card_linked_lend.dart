import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

/// Link credit card on the Split & Lend sheet.
///
/// EMI can sit on either side. Card purchase stays borrowed-only.
bool showsCreditCardLink(LendDirection direction, LendRecordKind kind) {
  if (kind == LendRecordKind.emi) return true;
  return direction == LendDirection.borrowed &&
      kind == LendRecordKind.cardPurchase;
}

/// Card id stored on the record. Lent EMI keeps it. Lent cash does not.
String? storedCreditCardId({
  required LendDirection direction,
  required LendRecordKind kind,
  String? creditCardId,
}) {
  final id = creditCardId?.trim();
  if (id == null || id.isEmpty) return null;
  if (!showsCreditCardLink(direction, kind)) return null;
  return id;
}

/// A purchase row is posted only for a borrowed EMI or card purchase.
///
/// Lent + card means this person owes you for an EMI already on the card.
/// It must not create a second swipe.
bool postsCardPurchase({
  required LendDirection direction,
  required LendRecordKind kind,
  String? creditCardId,
}) {
  if (direction != LendDirection.borrowed) return false;
  final id = creditCardId?.trim();
  if (id == null || id.isEmpty) return false;
  return kind == LendRecordKind.emi || kind == LendRecordKind.cardPurchase;
}

/// Borrowed EMI schedules already charged on [cardId].
List<LendRecord> borrowedEmisOnCard(List<LendRecord> records, String cardId) {
  return [
    for (final record in records)
      if (!record.isLent &&
          record.hasEmiSchedule &&
          record.creditCardId == cardId)
        record,
  ];
}

/// Vendor link kept only when that borrowed EMI is on [cardId].
///
/// With no card, any borrowed EMI schedule is still a valid pass-through.
/// This never creates a borrowed EMI.
String? vendorOnSameCard({
  required String? cardId,
  required String? vendorId,
  required List<LendRecord> records,
}) {
  if (vendorId == null || vendorId.isEmpty) return null;
  LendRecord? vendor;
  for (final record in records) {
    if (record.uuid == vendorId) {
      vendor = record;
      break;
    }
  }
  if (vendor == null || vendor.isLent || !vendor.hasEmiSchedule) return null;
  final card = cardId?.trim();
  if (card == null || card.isEmpty) return vendor.uuid;
  if (vendor.creditCardId != card) return null;
  return vendor.uuid;
}

/// When a card is chosen and exactly one borrowed EMI is already on it.
String? soleBorrowedEmiOnCard({
  required String cardId,
  required List<LendRecord> records,
}) {
  final onCard = borrowedEmisOnCard(records, cardId);
  if (onCard.length != 1) return null;
  return onCard.single.uuid;
}

/// One row in "Linked on this card".
class CardLinkedRow {
  const CardLinkedRow({required this.record, this.vendor});

  /// Lent person when this is a pair, otherwise the borrowed record.
  final LendRecord record;

  /// Borrowed EMI on this same card that the lent EMI pays through.
  final LendRecord? vendor;

  bool get isPassThroughPair => vendor != null;

  String get title {
    final item = record.itemName?.trim();
    if (item != null && item.isNotEmpty) return item;
    return record.personName;
  }

  String get subtitle {
    final progress = record.emiProgressLabel;
    final vendorRecord = vendor;
    if (vendorRecord != null) {
      final line =
          '${record.personName} owes you · you owe ${vendorRecord.personName}';
      return progress == null ? line : '$line · $progress';
    }
    if (record.isLent) {
      final line = '${record.personName} owes you';
      return progress == null ? line : '$line · $progress';
    }
    final kind = record.isEmi ? 'EMI' : 'Card purchase';
    return [
      'You owe',
      kind,
      record.personName,
      ?progress,
    ].join(' · ');
  }
}

bool _listedOnCard(LendRecord record, String cardId) {
  if (record.creditCardId != cardId) return false;
  if (record.isLent) return record.isEmi;
  return record.isEmi || record.kind == LendRecordKind.cardPurchase;
}

/// Lent EMIs with this card id are included. A lent EMI paired to a borrowed
/// EMI on the same card collapses into one pass-through row.
List<CardLinkedRow> linkedRowsForCard(List<LendRecord> records, String cardId) {
  final consumed = <String>{};
  final rows = <CardLinkedRow>[];

  for (final record in records) {
    if (consumed.contains(record.uuid)) continue;
    if (!_listedOnCard(record, cardId)) continue;

    if (record.isLent && record.isEmi) {
      final vendorId = record.linkedBorrowedRecordId;
      LendRecord? vendor;
      if (vendorId != null && vendorId.isNotEmpty) {
        for (final other in records) {
          if (other.uuid == vendorId) {
            vendor = other;
            break;
          }
        }
      }
      final paired =
          vendor != null &&
          !vendor.isLent &&
          vendor.isEmi &&
          vendor.creditCardId == cardId;
      if (paired) {
        consumed.add(vendor.uuid);
        rows.add(CardLinkedRow(record: record, vendor: vendor));
      } else {
        rows.add(CardLinkedRow(record: record));
      }
      continue;
    }

    LendRecord? lent;
    for (final other in records) {
      if (other.isLent &&
          other.isEmi &&
          other.creditCardId == cardId &&
          other.linkedBorrowedRecordId == record.uuid) {
        lent = other;
        break;
      }
    }
    if (lent != null) {
      consumed.add(lent.uuid);
      rows.add(CardLinkedRow(record: lent, vendor: record));
    } else {
      rows.add(CardLinkedRow(record: record));
    }
  }
  return rows;
}

/// Cash an EMI Pay action may book against salary or Available.
///
/// A card-linked EMI is paid when the statement is paid, so this is zero.
/// Collecting the lent side of that card is pass-through, so this is zero.
double emiPaySalaryDelta({
  required bool linkedToCard,
  required double paidDelta,
  bool passThrough = false,
}) {
  if (paidDelta <= 0) return 0;
  if (linkedToCard || passThrough) return 0;
  return paidDelta;
}
