import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/constants/app_constants.dart';

void main() {
  group('findBankBrand', () {
    test('matches the canonical name', () {
      expect(findBankBrand('HDFC Bank')?.id, 'hdfc');
      expect(findBankBrand('State Bank of India')?.id, 'sbi');
      expect(findBankBrand('Standard Chartered')?.id, 'standard-chartered');
    });

    test('ignores case, spacing and punctuation', () {
      for (final input in ['hdfc', 'HDFC', ' hdfc  bank ', 'H.D.F.C. Bank']) {
        expect(findBankBrand(input)?.id, 'hdfc', reason: input);
      }
    });

    test('tolerates corporate suffixes', () {
      expect(findBankBrand('HDFC Bank Ltd')?.id, 'hdfc');
      expect(findBankBrand('Kotak Mahindra Bank Limited')?.id, 'kotak');
    });

    test('matches a brand fragment inside a longer label', () {
      expect(findBankBrand('SBI Card Elite')?.id, 'sbi');
      expect(findBankBrand('Axis Bank Magnus Credit Card')?.id, 'axis');
      expect(findBankBrand('IDFC First Select')?.id, 'idfc-first');
    });

    test('prefers the longest matching alias', () {
      // "sbi" appears inside neither, but this guards the general case that a
      // short alias must not beat a longer, more specific one.
      expect(
        findBankBrand('Standard Chartered Bank')?.id,
        'standard-chartered',
      );
      expect(findBankBrand('Union Bank of India')?.id, 'union');
    });

    test('returns null for banks we have no data for', () {
      expect(findBankBrand('Saraswat Co-operative Bank'), isNull);
      expect(findBankBrand(''), isNull);
      expect(findBankBrand(null), isNull);
    });
  });

  group('resolveBankBrand', () {
    test('never returns null, even for an unknown bank', () {
      final brand = resolveBankBrand('Saraswat Co-operative Bank');
      expect(brand.hasLogo, isFalse);
      expect(brand.monogram, isNotEmpty);
      expect(brand.name, 'Saraswat Co-operative Bank');
    });

    test('builds a monogram from significant words only', () {
      // A hyphenated word contributes a single initial.
      expect(resolveBankBrand('Saraswat Co-operative Bank').monogram, 'SC');
      expect(resolveBankBrand('Tamilnad Mercantile').monogram, 'TM');
      // "Bank" and "of" are filler, so they do not become initials, which
      // leaves one significant word and falls through to the prefix rule.
      expect(resolveBankBrand('Bank of Nowhere').monogram, 'NOW');
    });

    test('falls back to a prefix for single-word names', () {
      expect(resolveBankBrand('Equitas').monogram, 'EQU');
      expect(resolveBankBrand('Jana').monogram, 'JANA');
    });

    test('handles an empty name without throwing', () {
      final brand = resolveBankBrand('');
      expect(brand.monogram, 'BANK');
      expect(brand.name, 'Bank');
    });

    test('assigns the same colour to the same name every time', () {
      final a = resolveBankBrand('Saraswat Co-operative Bank');
      final b = resolveBankBrand('saraswat co-operative bank');
      expect(a.primary, b.primary);
    });
  });

  group('networkBrandFor', () {
    test('every network resolves', () {
      for (final network in CreditCardNetwork.values) {
        expect(networkBrandFor(network).network, network);
      }
    });

    test('the four real networks have both light and dark marks', () {
      for (final network in [
        CreditCardNetwork.visa,
        CreditCardNetwork.mastercard,
        CreditCardNetwork.rupay,
        CreditCardNetwork.amex,
      ]) {
        final brand = networkBrandFor(network);
        expect(brand.assetFor(onDark: false), isNotNull, reason: brand.label);
        expect(brand.assetFor(onDark: true), isNotNull, reason: brand.label);
      }
    });

    test('"other" has no asset so callers fall back to the label', () {
      final brand = networkBrandFor(CreditCardNetwork.other);
      expect(brand.hasAsset, isFalse);
      expect(brand.assetFor(onDark: true), isNull);
    });
  });

  group('pickerBankBrands', () {
    test('lists every known brand, logos first', () {
      final picker = pickerBankBrands;
      expect(picker.length, knownBankBrands.length);
      final firstWithoutLogo = picker.indexWhere((b) => !b.hasLogo);
      final lastWithLogo = picker.lastIndexWhere((b) => b.hasLogo);
      expect(lastWithLogo, lessThan(firstWithoutLogo));
    });

    test('brand ids are unique', () {
      final ids = knownBankBrands.map((b) => b.id).toList();
      expect(ids.toSet().length, ids.length);
    });
  });

  group('bankBrandById', () {
    test('round-trips a persisted id', () {
      for (final brand in knownBankBrands) {
        expect(bankBrandById(brand.id), same(brand));
      }
    });

    test('returns null for an unknown or absent id', () {
      expect(bankBrandById('nope'), isNull);
      expect(bankBrandById(null), isNull);
    });
  });
}
