class AppCurrency {
  const AppCurrency({
    required this.code,
    required this.symbol,
    required this.name,
    required this.locale,
  });

  final String code;
  final String symbol;
  final String name;
  final String locale;

  String get label => '$name ($symbol)';
}

class AppCurrencies {
  AppCurrencies._();

  static const defaultCode = 'INR';

  static const List<AppCurrency> all = [
    AppCurrency(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
      locale: 'en_IN',
    ),
    AppCurrency(code: 'USD', symbol: r'$', name: 'US Dollar', locale: 'en_US'),
    AppCurrency(code: 'EUR', symbol: '€', name: 'Euro', locale: 'de_DE'),
    AppCurrency(
      code: 'GBP',
      symbol: '£',
      name: 'British Pound',
      locale: 'en_GB',
    ),
    AppCurrency(
      code: 'AED',
      symbol: 'د.إ',
      name: 'UAE Dirham',
      locale: 'ar_AE',
    ),
    AppCurrency(code: 'SAR', symbol: '﷼', name: 'Saudi Riyal', locale: 'ar_SA'),
    AppCurrency(
      code: 'SGD',
      symbol: r'S$',
      name: 'Singapore Dollar',
      locale: 'en_SG',
    ),
    AppCurrency(
      code: 'CAD',
      symbol: r'C$',
      name: 'Canadian Dollar',
      locale: 'en_CA',
    ),
    AppCurrency(
      code: 'AUD',
      symbol: r'A$',
      name: 'Australian Dollar',
      locale: 'en_AU',
    ),
    AppCurrency(
      code: 'JPY',
      symbol: '¥',
      name: 'Japanese Yen',
      locale: 'ja_JP',
    ),
    AppCurrency(
      code: 'CNY',
      symbol: '¥',
      name: 'Chinese Yuan',
      locale: 'zh_CN',
    ),
    AppCurrency(
      code: 'CHF',
      symbol: 'CHF',
      name: 'Swiss Franc',
      locale: 'de_CH',
    ),
    AppCurrency(
      code: 'MYR',
      symbol: 'RM',
      name: 'Malaysian Ringgit',
      locale: 'ms_MY',
    ),
    AppCurrency(code: 'THB', symbol: '฿', name: 'Thai Baht', locale: 'th_TH'),
    AppCurrency(
      code: 'PKR',
      symbol: '₨',
      name: 'Pakistani Rupee',
      locale: 'ur_PK',
    ),
    AppCurrency(
      code: 'BDT',
      symbol: '৳',
      name: 'Bangladeshi Taka',
      locale: 'bn_BD',
    ),
    AppCurrency(
      code: 'NPR',
      symbol: '₨',
      name: 'Nepalese Rupee',
      locale: 'ne_NP',
    ),
    AppCurrency(
      code: 'KWD',
      symbol: 'د.ك',
      name: 'Kuwaiti Dinar',
      locale: 'ar_KW',
    ),
    AppCurrency(
      code: 'QAR',
      symbol: 'ر.ق',
      name: 'Qatari Riyal',
      locale: 'ar_QA',
    ),
    AppCurrency(
      code: 'BHD',
      symbol: '.د.ب',
      name: 'Bahraini Dinar',
      locale: 'ar_BH',
    ),
    AppCurrency(
      code: 'NZD',
      symbol: r'NZ$',
      name: 'New Zealand Dollar',
      locale: 'en_NZ',
    ),
    AppCurrency(
      code: 'ZAR',
      symbol: 'R',
      name: 'South African Rand',
      locale: 'en_ZA',
    ),
    AppCurrency(
      code: 'IDR',
      symbol: 'Rp',
      name: 'Indonesian Rupiah',
      locale: 'id_ID',
    ),
    AppCurrency(
      code: 'KRW',
      symbol: '₩',
      name: 'South Korean Won',
      locale: 'ko_KR',
    ),
    AppCurrency(
      code: 'TRY',
      symbol: '₺',
      name: 'Turkish Lira',
      locale: 'tr_TR',
    ),
  ];

  static AppCurrency byCode(String code) {
    return all.firstWhere((c) => c.code == code, orElse: () => all.first);
  }
}
