import 'package:flutter/material.dart';
import 'package:mysphere/core/constants/app_constants.dart';

/// Brand identity for card networks and issuing banks.
///
/// `CreditCard.bankName` is free text, so [resolveBankBrand] maps whatever the
/// user typed ("HDFC", "hdfc bank", "HDFC Bank Ltd") onto a known brand, and
/// falls back to a deterministic monogram badge when there is no match. That
/// fallback is why the resolver never returns null — nothing should ever
/// render blank.

const String _networkDir = 'assets/brands/networks';
const String _bankDir = 'assets/brands/banks';

/// A card network mark.
class NetworkBrand {
  const NetworkBrand({
    required this.network,
    required this.label,
    required this.primary,
    this.assetOnLight,
    this.assetOnDark,
    this.logoHeight = 24,
  });

  final CreditCardNetwork network;
  final String label;

  /// Brand colour, used when there is no asset to draw.
  final Color primary;

  /// Full-colour mark, for light app surfaces.
  final String? assetOnLight;

  /// Reverse mark, for the card plastic and dark surfaces. Some marks
  /// (Mastercard's circles, the Amex box) read fine either way and still get
  /// their own entry so callers do not have to special-case them.
  final String? assetOnDark;

  /// Optical height at a 1x card scale. These differ per brand because the
  /// marks have wildly different aspect ratios — Visa is 3:1, Amex is square —
  /// so matching their heights would make Amex look twice as large.
  final double logoHeight;

  bool get hasAsset => assetOnLight != null;

  /// The asset to draw on a surface of the given brightness.
  String? assetFor({required bool onDark}) =>
      onDark ? (assetOnDark ?? assetOnLight) : assetOnLight;
}

const _visa = NetworkBrand(
  network: CreditCardNetwork.visa,
  label: 'Visa',
  primary: Color(0xFF1434CB),
  assetOnLight: '$_networkDir/visa.svg',
  assetOnDark: '$_networkDir/visa-light.svg',
  logoHeight: 20,
);

const _mastercard = NetworkBrand(
  network: CreditCardNetwork.mastercard,
  label: 'Mastercard',
  primary: Color(0xFFEB001B),
  assetOnLight: '$_networkDir/mastercard.svg',
  assetOnDark: '$_networkDir/mastercard-light.svg',
  logoHeight: 30,
);

const _rupay = NetworkBrand(
  network: CreditCardNetwork.rupay,
  label: 'RuPay',
  primary: Color(0xFF1B3281),
  assetOnLight: '$_networkDir/rupay.svg',
  assetOnDark: '$_networkDir/rupay-light.svg',
  logoHeight: 19,
);

const _amex = NetworkBrand(
  network: CreditCardNetwork.amex,
  label: 'Amex',
  primary: Color(0xFF016FD0),
  assetOnLight: '$_networkDir/amex.svg',
  assetOnDark: '$_networkDir/amex.svg',
  logoHeight: 34,
);

const _otherNetwork = NetworkBrand(
  network: CreditCardNetwork.other,
  label: 'Card',
  primary: Color(0xFF64748B),
);

NetworkBrand networkBrandFor(CreditCardNetwork network) {
  return switch (network) {
    CreditCardNetwork.visa => _visa,
    CreditCardNetwork.mastercard => _mastercard,
    CreditCardNetwork.rupay => _rupay,
    CreditCardNetwork.amex => _amex,
    CreditCardNetwork.other => _otherNetwork,
  };
}

/// An issuing bank.
class BankBrand {
  const BankBrand({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.monogram,
    this.logoAsset,
    this.aliases = const [],
  });

  /// Stable identifier, safe to persist.
  final String id;

  /// Canonical display name, e.g. "HDFC Bank".
  final String name;

  /// Brand colour. Drives the card gradient and the monogram badge.
  final Color primary;

  /// Second gradient stop.
  final Color secondary;

  /// Shown when there is no logo asset.
  final String monogram;

  /// Full-colour SVG, or null when we have no mark for this bank yet.
  final String? logoAsset;

  /// Extra spellings users type. Matching is normalised, so "HDFC Bank Ltd."
  /// resolves without needing an entry.
  final List<String> aliases;

  bool get hasLogo => logoAsset != null;

  List<Color> get gradient => [primary, secondary];
}

/// Banks we have brand data for. Entries with a [BankBrand.logoAsset] render
/// the real mark; the rest render a monogram in their brand colour, which is
/// why a bank can be listed here before its SVG is added.
const List<BankBrand> knownBankBrands = [
  BankBrand(
    id: 'hdfc',
    name: 'HDFC Bank',
    primary: Color(0xFF004C8F),
    secondary: Color(0xFF002E56),
    monogram: 'HDFC',
    logoAsset: '$_bankDir/hdfc.svg',
    aliases: ['hdfc'],
  ),
  BankBrand(
    id: 'sbi',
    name: 'State Bank of India',
    primary: Color(0xFF22409A),
    secondary: Color(0xFF14265E),
    monogram: 'SBI',
    logoAsset: '$_bankDir/sbi.svg',
    aliases: ['sbi', 'statebankofindia', 'statebank', 'sbicard'],
  ),
  BankBrand(
    id: 'icici',
    name: 'ICICI Bank',
    primary: Color(0xFFAE282E),
    secondary: Color(0xFF6E171B),
    monogram: 'ICICI',
    aliases: ['icici'],
  ),
  BankBrand(
    id: 'axis',
    name: 'Axis Bank',
    primary: Color(0xFFAE285D),
    secondary: Color(0xFF6B1839),
    monogram: 'AXIS',
    logoAsset: '$_bankDir/axis.svg',
    aliases: ['axis'],
  ),
  BankBrand(
    id: 'kotak',
    name: 'Kotak Mahindra Bank',
    primary: Color(0xFF003874),
    secondary: Color(0xFF00203F),
    monogram: 'KOTAK',
    aliases: ['kotak', 'kotakmahindra'],
  ),
  BankBrand(
    id: 'indusind',
    name: 'IndusInd Bank',
    primary: Color(0xFF98272A),
    secondary: Color(0xFF5C1719),
    monogram: 'INDUS',
    logoAsset: '$_bankDir/indusind.svg',
    aliases: ['indusind', 'indus'],
  ),
  BankBrand(
    id: 'idfc-first',
    name: 'IDFC First Bank',
    primary: Color(0xFF9E1B32),
    secondary: Color(0xFF61101E),
    monogram: 'IDFC',
    aliases: ['idfc', 'idfcfirst'],
  ),
  BankBrand(
    id: 'rbl',
    name: 'RBL Bank',
    primary: Color(0xFFC8102E),
    secondary: Color(0xFF7A0A1C),
    monogram: 'RBL',
    aliases: ['rbl', 'ratnakar'],
  ),
  BankBrand(
    id: 'yes',
    name: 'Yes Bank',
    primary: Color(0xFF005192),
    secondary: Color(0xFF002F55),
    monogram: 'YES',
    logoAsset: '$_bankDir/yes.svg',
    aliases: ['yesbank'],
  ),
  BankBrand(
    id: 'pnb',
    name: 'Punjab National Bank',
    primary: Color(0xFFA20E37),
    secondary: Color(0xFF640821),
    monogram: 'PNB',
    logoAsset: '$_bankDir/pnb.svg',
    aliases: ['pnb', 'punjabnational'],
  ),
  BankBrand(
    id: 'canara',
    name: 'Canara Bank',
    primary: Color(0xFF019EEC),
    secondary: Color(0xFF01608F),
    monogram: 'CNRB',
    logoAsset: '$_bankDir/canara.svg',
    aliases: ['canara'],
  ),
  BankBrand(
    id: 'union',
    name: 'Union Bank of India',
    primary: Color(0xFF00579C),
    secondary: Color(0xFF00355F),
    monogram: 'UBI',
    logoAsset: '$_bankDir/union.svg',
    aliases: ['unionbank', 'unionbankofindia'],
  ),
  BankBrand(
    id: 'citi',
    name: 'Citibank',
    primary: Color(0xFF003B70),
    secondary: Color(0xFF002343),
    monogram: 'CITI',
    logoAsset: '$_bankDir/citi.svg',
    aliases: ['citi', 'citibank'],
  ),
  BankBrand(
    id: 'hsbc',
    name: 'HSBC',
    primary: Color(0xFFDB0011),
    secondary: Color(0xFF85000A),
    monogram: 'HSBC',
    logoAsset: '$_bankDir/hsbc.svg',
    aliases: ['hsbc'],
  ),
  BankBrand(
    id: 'standard-chartered',
    name: 'Standard Chartered',
    primary: Color(0xFF0473EA),
    secondary: Color(0xFF01458F),
    monogram: 'SC',
    logoAsset: '$_bankDir/standard-chartered.svg',
    aliases: ['standardchartered', 'scb', 'stanchart'],
  ),
  BankBrand(
    id: 'bandhan',
    name: 'Bandhan Bank',
    primary: Color(0xFFB7212F),
    secondary: Color(0xFF6E141C),
    monogram: 'BDN',
    logoAsset: '$_bankDir/bandhan.svg',
    aliases: ['bandhan'],
  ),
  BankBrand(
    id: 'bob',
    name: 'Bank of Baroda',
    primary: Color(0xFFF05A28),
    secondary: Color(0xFF9C3413),
    monogram: 'BOB',
    aliases: ['bankofbaroda', 'baroda', 'bob'],
  ),
  BankBrand(
    id: 'federal',
    name: 'Federal Bank',
    primary: Color(0xFF003F7F),
    secondary: Color(0xFF00264D),
    monogram: 'FED',
    aliases: ['federal'],
  ),
  BankBrand(
    id: 'au',
    name: 'AU Small Finance Bank',
    primary: Color(0xFF5E2750),
    secondary: Color(0xFF3A1832),
    monogram: 'AU',
    aliases: ['ausmallfinance', 'aubank'],
  ),
  BankBrand(
    id: 'idbi',
    name: 'IDBI Bank',
    primary: Color(0xFF009639),
    secondary: Color(0xFF005C23),
    monogram: 'IDBI',
    aliases: ['idbi'],
  ),
  BankBrand(
    id: 'indian',
    name: 'Indian Bank',
    primary: Color(0xFF1B3F8B),
    secondary: Color(0xFF102654),
    monogram: 'IB',
    aliases: ['indianbank'],
  ),
  BankBrand(
    id: 'amex-bank',
    name: 'American Express',
    primary: Color(0xFF016FD0),
    secondary: Color(0xFF01447F),
    monogram: 'AMEX',
    logoAsset: '$_networkDir/amex.svg',
    aliases: ['americanexpress', 'amex'],
  ),
];

/// Fallback palette for banks we do not know. Indexing by a stable hash of the
/// name means the same bank always gets the same colour.
const List<List<Color>> _fallbackPalette = [
  [Color(0xFF0F766E), Color(0xFF064E4A)],
  [Color(0xFF1D4ED8), Color(0xFF122F82)],
  [Color(0xFF7C3AED), Color(0xFF4A2390)],
  [Color(0xFFB45309), Color(0xFF6D3306)],
  [Color(0xFFBE185D), Color(0xFF730F38)],
  [Color(0xFF0E7490), Color(0xFF084653)],
  [Color(0xFF4D7C0F), Color(0xFF2E4A09)],
  [Color(0xFF9F1239), Color(0xFF610B23)],
];

/// Strip everything that varies between how two people write the same bank
/// name: case, spaces, punctuation, and the boilerplate suffixes.
String _normalise(String raw) {
  var s = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  for (final suffix in const ['limited', 'ltd', 'pvt', 'private']) {
    if (s.endsWith(suffix)) s = s.substring(0, s.length - suffix.length);
  }
  return s;
}

/// Every alias for a brand, including its id and canonical name, normalised
/// and sorted longest-first. Longest-first matters: without it "sbi" could
/// win over "standardchartered" on a query containing both fragments.
final Map<String, List<String>> _aliasIndex = {
  for (final b in knownBankBrands)
    b.id:
        <String>{
            _normalise(b.id),
            _normalise(b.name),
            ...b.aliases.map(_normalise),
          }.where((a) => a.length >= 2).toList()
          ..sort((a, b) => b.length.compareTo(a.length)),
};

final Map<String, BankBrand> _byId = {for (final b in knownBankBrands) b.id: b};

/// Look up a bank brand by its persisted [BankBrand.id].
BankBrand? bankBrandById(String? id) => id == null ? null : _byId[id];

/// Match free-text [bankName] to a known brand, or null if nothing fits.
///
/// Tries an exact normalised match first, then substring matching against the
/// longest alias, so "HDFC Bank Credit Card" still resolves to HDFC.
BankBrand? findBankBrand(String? bankName) {
  if (bankName == null) return null;
  final query = _normalise(bankName);
  if (query.isEmpty) return null;

  for (final brand in knownBankBrands) {
    if (_aliasIndex[brand.id]!.contains(query)) return brand;
  }

  BankBrand? best;
  var bestLength = 0;
  for (final brand in knownBankBrands) {
    for (final alias in _aliasIndex[brand.id]!) {
      // Two-character aliases would match far too eagerly inside a longer
      // string, so they only count on an exact hit, handled above.
      if (alias.length < 3) continue;
      if (query.contains(alias) && alias.length > bestLength) {
        best = brand;
        bestLength = alias.length;
      }
    }
  }
  return best;
}

/// Monogram for an unknown bank: initials of the first two significant words,
/// or the first three letters when there is only one word.
String _monogramFor(String bankName) {
  // Split on whitespace only. Hyphens stay inside a word so "Co-operative"
  // contributes one initial rather than two.
  final words = bankName
      .split(RegExp(r'[\s_]+'))
      .map((w) => w.replaceAll(RegExp(r'[^A-Za-z0-9]'), ''))
      .where((w) => w.isNotEmpty)
      .where(
        (w) => !const {
          'bank',
          'of',
          'the',
          'ltd',
          'limited',
        }.contains(w.toLowerCase()),
      )
      .toList();

  if (words.isEmpty) return 'BANK';
  if (words.length == 1) {
    final w = words.first;
    return (w.length <= 4 ? w : w.substring(0, 3)).toUpperCase();
  }
  return words.take(3).map((w) => w[0]).join().toUpperCase();
}

/// Stable non-negative hash, so palette choice does not shift between runs.
int _stableHash(String s) {
  var h = 0;
  for (final unit in s.codeUnits) {
    h = (h * 31 + unit) & 0x1FFFFFFF;
  }
  return h;
}

/// Build a monogram-only brand for a bank we have no data for.
BankBrand _fallbackBrand(String bankName) {
  final trimmed = bankName.trim();
  final palette =
      _fallbackPalette[_stableHash(_normalise(trimmed)) %
          _fallbackPalette.length];
  return BankBrand(
    id: 'custom:${_normalise(trimmed)}',
    name: trimmed.isEmpty ? 'Bank' : trimmed,
    primary: palette[0],
    secondary: palette[1],
    monogram: _monogramFor(trimmed),
  );
}

/// Resolve free-text [bankName] to a brand, always. Unknown banks come back as
/// a monogram badge in a deterministic colour rather than nothing at all.
BankBrand resolveBankBrand(String? bankName) {
  final matched = findBankBrand(bankName);
  if (matched != null) return matched;
  return _fallbackBrand(bankName ?? '');
}

/// Brands to offer in the bank picker: the ones with real logos first, since
/// those are the ones that look best on a card, then the rest alphabetically.
List<BankBrand> get pickerBankBrands {
  final withLogo = knownBankBrands.where((b) => b.hasLogo).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  final withoutLogo = knownBankBrands.where((b) => !b.hasLogo).toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return [...withLogo, ...withoutLogo];
}
