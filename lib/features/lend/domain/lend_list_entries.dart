import 'package:mysphere/features/lend/domain/entities/lend_record.dart';

class LendListEntry {
  const LendListEntry({required this.record, this.linkedVendor});

  /// Person who owes you, or a standalone record.
  final LendRecord record;

  /// Vendor / card EMI this lent record pays through.
  final LendRecord? linkedVendor;

  bool get isPassThroughPair => linkedVendor != null;
}

/// Collapse a lent EMI and its linked vendor EMI into one list row.
List<LendListEntry> groupLinkedLendRecords(List<LendRecord> list) {
  final byId = {for (final record in list) record.uuid: record};
  final consumed = <String>{};
  final entries = <LendListEntry>[];

  for (final record in list) {
    if (consumed.contains(record.uuid)) continue;

    if (record.isLent) {
      final vendorId = record.linkedBorrowedRecordId;
      final vendor = vendorId == null || vendorId.isEmpty
          ? null
          : byId[vendorId];
      if (vendor != null && !vendor.isLent) {
        consumed
          ..add(record.uuid)
          ..add(vendor.uuid);
        entries.add(LendListEntry(record: record, linkedVendor: vendor));
        continue;
      }
    } else {
      LendRecord? lent;
      for (final other in list) {
        if (other.isLent && other.linkedBorrowedRecordId == record.uuid) {
          lent = other;
          break;
        }
      }
      if (lent != null) {
        consumed
          ..add(record.uuid)
          ..add(lent.uuid);
        entries.add(LendListEntry(record: lent, linkedVendor: record));
        continue;
      }
    }

    consumed.add(record.uuid);
    entries.add(LendListEntry(record: record));
  }
  return entries;
}

String? passThroughCaption(LendRecord record, List<LendRecord> all) {
  if (record.isLent) {
    final id = record.linkedBorrowedRecordId;
    if (id == null || id.isEmpty) return null;
    for (final other in all) {
      if (other.uuid == id) {
        return 'Collect · covers ${other.personName}';
      }
    }
    return 'Collect · covers their card EMI';
  }
  for (final other in all) {
    if (other.isLent && other.linkedBorrowedRecordId == record.uuid) {
      return 'Covered by ${other.personName} · on the card bill';
    }
  }
  return null;
}
