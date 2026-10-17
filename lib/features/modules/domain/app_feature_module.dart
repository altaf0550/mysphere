import 'package:flutter/material.dart';
import 'package:mysphere/core/constants/app_icons.dart';

/// Optional product areas. Cashflow (income/expense) is always on.
///
/// Defaults match starter paths A+B: money in/out + lend/borrow.
enum AppFeatureModule {
  lend,
  creditCards,
  emiFinance,
  salaryBudgets,
  investments,
  goals,
  recurring,
  reportsComingUp,
}

extension AppFeatureModuleX on AppFeatureModule {
  String get id => name;

  String get title => switch (this) {
    AppFeatureModule.lend => 'Lend & borrow',
    AppFeatureModule.creditCards => 'Credit cards',
    AppFeatureModule.emiFinance => 'EMI & finance',
    AppFeatureModule.salaryBudgets => 'Salary budgets',
    AppFeatureModule.investments => 'Investments & SIPs',
    AppFeatureModule.goals => 'Goals / sinking funds',
    AppFeatureModule.recurring => 'Monthly income & bills',
    AppFeatureModule.reportsComingUp => 'Reports & Coming up',
  };

  String get subtitle => switch (this) {
    AppFeatureModule.lend => 'Money with people — cash, EMI, card splits.',
    AppFeatureModule.creditCards => 'Cards, bills, and dues.',
    AppFeatureModule.emiFinance => 'Installment and interest schedules.',
    AppFeatureModule.salaryBudgets => 'Split income into envelopes.',
    AppFeatureModule.investments => 'MF, stocks, chit, savings pots.',
    AppFeatureModule.goals => 'Save toward a target.',
    AppFeatureModule.recurring => 'Items that return each period.',
    AppFeatureModule.reportsComingUp => 'Statements and next-period preview.',
  };

  IconData get icon => switch (this) {
    AppFeatureModule.lend => AppIcons.lend,
    AppFeatureModule.creditCards => AppIcons.creditCard,
    AppFeatureModule.emiFinance => AppIcons.emi,
    AppFeatureModule.salaryBudgets => AppIcons.wallet,
    AppFeatureModule.investments => AppIcons.portfolio,
    AppFeatureModule.goals => AppIcons.piggyBank,
    AppFeatureModule.recurring => AppIcons.calendar,
    AppFeatureModule.reportsComingUp => AppIcons.receipt,
  };

  /// On for every new account (paths A + B).
  bool get defaultEnabled => switch (this) {
    AppFeatureModule.lend => true,
    AppFeatureModule.creditCards => false,
    AppFeatureModule.emiFinance => false,
    AppFeatureModule.salaryBudgets => false,
    AppFeatureModule.investments => false,
    AppFeatureModule.goals => false,
    AppFeatureModule.recurring => false,
    AppFeatureModule.reportsComingUp => false,
  };
}

/// How often the user usually receives income (daily wage → monthly salary).
enum IncomeCadence { daily, weekly, monthly }

extension IncomeCadenceX on IncomeCadence {
  String get title => switch (this) {
    IncomeCadence.daily => 'Daily',
    IncomeCadence.weekly => 'Weekly',
    IncomeCadence.monthly => 'Monthly',
  };

  String get subtitle => switch (this) {
    IncomeCadence.daily => 'Daily wage or day-by-day earnings.',
    IncomeCadence.weekly => 'Paid once a week.',
    IncomeCadence.monthly => 'Salary or monthly income.',
  };

  /// Balance card income metric — semantic (dashboard is still month-scoped).
  String get balanceIncomeLabel => switch (this) {
    IncomeCadence.daily => 'Wages',
    IncomeCadence.weekly => 'Pay',
    IncomeCadence.monthly => 'Income',
  };

  /// Breakdown sheet primary income line.
  String get salaryBreakdownLabel => switch (this) {
    IncomeCadence.daily => 'Earnings',
    IncomeCadence.weekly => 'Weekly pay',
    IncomeCadence.monthly => 'Salary',
  };

  /// Quick-add income tile subtitle.
  String get quickAddIncomeSubtitle => switch (this) {
    IncomeCadence.daily => 'Day wage',
    IncomeCadence.weekly => 'Weekly pay',
    IncomeCadence.monthly => 'Salary',
  };

  /// Title field hint when adding income.
  String get incomeTitleHint => switch (this) {
    IncomeCadence.daily => 'e.g. Today\'s wage',
    IncomeCadence.weekly => 'e.g. Weekly pay',
    IncomeCadence.monthly => 'e.g. Salary',
  };

  /// Tip under the add-income form (when monthly-repeat is hidden).
  String get incomeLogTip => switch (this) {
    IncomeCadence.daily =>
      'Log each day\'s wage as you earn it. Fresh days stay empty until you add them.',
    IncomeCadence.weekly =>
      'Log pay when it arrives each week. Use Records to review the month.',
    IncomeCadence.monthly =>
      'Saved as a monthly item. Each fresh month you can preview and approve it into your records.',
  };

  /// Monthly-repeat templates fit salaried / bill rhythms, not day wages.
  bool get showsIncomeMonthlyRepeat => this == IncomeCadence.monthly;
}

/// App languages. English is default; Indic + Urdu/Arabic for regional users.
class AppLocaleOption {
  const AppLocaleOption({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.locale,
  });

  final String code;
  final String englishName;
  final String nativeName;
  final Locale locale;

  static const english = AppLocaleOption(
    code: 'en',
    englishName: 'English',
    nativeName: 'English',
    locale: Locale('en'),
  );

  static const hindi = AppLocaleOption(
    code: 'hi',
    englishName: 'Hindi',
    nativeName: 'हिन्दी',
    locale: Locale('hi'),
  );

  static const telugu = AppLocaleOption(
    code: 'te',
    englishName: 'Telugu',
    nativeName: 'తెలుగు',
    locale: Locale('te'),
  );

  static const bengali = AppLocaleOption(
    code: 'bn',
    englishName: 'Bengali',
    nativeName: 'বাংলা',
    locale: Locale('bn'),
  );

  static const urdu = AppLocaleOption(
    code: 'ur',
    englishName: 'Urdu',
    nativeName: 'اردو',
    locale: Locale('ur'),
  );

  static const arabic = AppLocaleOption(
    code: 'ar',
    englishName: 'Arabic',
    nativeName: 'العربية',
    locale: Locale('ar'),
  );

  /// Top India languages + Urdu/Arabic as requested.
  static const all = [english, hindi, telugu, bengali, urdu, arabic];

  static AppLocaleOption byCode(String? code) {
    for (final o in all) {
      if (o.code == code) return o;
    }
    return english;
  }

  bool get usesIndicOrRtlScript => code != 'en';
}
