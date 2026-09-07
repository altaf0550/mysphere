/// Digits stored on a lend record. Empty input becomes null.
String? storedContactPhone(String? raw) {
  final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  return digits;
}

/// Country-code digits for `https://wa.me/<digits>`.
///
/// 10-digit numbers are treated as Indian mobiles (`91…`).
String? whatsAppDestinationDigits(String? raw) {
  var digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return null;
  if (digits.startsWith('00')) {
    digits = digits.substring(2);
  }
  if (digits.startsWith('0') && digits.length == 11) {
    digits = digits.substring(1);
  }
  if (digits.length == 10) {
    digits = '91$digits';
  }
  if (digits.length < 11 || digits.length > 15) return null;
  return digits;
}
