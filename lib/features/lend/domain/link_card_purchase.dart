import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';

/// Picks an existing card swipe to attach to a borrowed EMI / card purchase.
///
/// Prefers [preferActivityId] (convert-from-purchase) even if the EMI total
/// later includes interest. Otherwise matches the same card + amount, and
/// the same calendar day when [date] is set.
CreditCardActivity? findPurchaseToLink({
  required List<CreditCardActivity> activities,
  required String cardId,
  required double amount,
  DateTime? date,
  String? preferActivityId,
  String? alreadyLinkedToRecordId,
}) {
  if (preferActivityId != null && preferActivityId.isNotEmpty) {
    for (final activity in activities) {
      if (activity.uuid == preferActivityId &&
          activity.type == CreditCardActivityType.purchase &&
          activity.cardId == cardId) {
        return activity;
      }
    }
  }

  final matches = activities.where((activity) {
    if (activity.type != CreditCardActivityType.purchase) return false;
    if (activity.cardId != cardId) return false;
    if ((activity.amount - amount).abs() >= 0.01) return false;
    final linked = activity.linkedLendRecordId;
    if (linked == null || linked.isEmpty) return true;
    return alreadyLinkedToRecordId != null && linked == alreadyLinkedToRecordId;
  }).toList();

  if (matches.isEmpty) return null;
  if (date != null) {
    for (final activity in matches) {
      if (activity.date.year == date.year &&
          activity.date.month == date.month &&
          activity.date.day == date.day) {
        return activity;
      }
    }
  }
  return matches.first;
}
