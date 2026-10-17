class AppConstants {
  AppConstants._();

  static const appName = 'My Sphere';
  static const storeTitle = 'My Sphere';
  static const tagline = 'Your Life. Organized.';

  static const currencySymbol = '₹';
  static const currencyCode = 'INR';
  static const locale = 'en_IN';

  static const defaultFont = 'Plus Jakarta Sans';
  static const supportedFonts = [
    'Inter',
    'Plus Jakarta Sans',
    'Outfit',
    'Noto Sans',
    'Roboto',
  ];

  /// Better glyph coverage for Hindi / Telugu / Bengali / Urdu / Arabic.
  static const scriptSafeFont = 'Noto Sans';
}

enum TransactionType { income, expense, transfer }

enum PaymentMethod { cash, card, upi, bankTransfer, other }

enum LendDirection { lent, borrowed }

enum LendStatus { pending, partial, settled }

enum LendRecordKind { cash, emi, cardPurchase, finance }

enum EmiInstallmentStatus { pending, partial, paid, overdue }

enum FinanceRepaymentStyle {
  reducingBalance,
  interestOnlyThenPrincipal,
  fullSettlementAtEnd,
}

enum FinanceInstallmentStatus { pending, partial, paid, overdue }

enum InvestmentType { mutualFund, stock, chitFund, savings }

enum InvestmentPlan { oneTime, sip }

/// Where a [InvestmentType.savings] holding lives.
enum SavingsPlace { cash, bank }

enum SavingsMovement { deposit, withdraw, setBalance }

/// Where an expense is funded from.
enum SpendFrom { salary, savings, passThrough }

/// Whether a SIP is still deducting / scheduled.
enum SipStatus { live, stopped }

enum CreditCardNetwork { visa, mastercard, rupay, amex, other }

enum CreditCardActivityType {
  /// Purchase / swipe — increases outstanding.
  purchase,

  /// Bill payment from salary/bank — decreases outstanding.
  payment,

  /// Cash-out cycle (rent/fee/ATM) — increases outstanding + optional charges.
  cashDraw,

  /// Interest, GST, late fee, forex markup, etc.
  charge,

  /// Manual correction by user.
  adjustment,
}

enum AppFontFamily {
  inter('Inter'),
  plusJakartaSans('Plus Jakarta Sans'),
  outfit('Outfit'),
  roboto('Roboto');

  const AppFontFamily(this.label);
  final String label;
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.iconName,
    required this.colorHex,
    required this.isIncome,
  });

  final String id;
  final String name;
  final String iconName;
  final int colorHex;
  final bool isIncome;
}

class AppCategories {
  AppCategories._();

  static const income = [
    CategoryItem(
      id: 'salary',
      name: 'Salary',
      iconName: 'wallet',
      colorHex: 0xFF0D9488,
      isIncome: true,
    ),
    CategoryItem(
      id: 'business',
      name: 'Business',
      iconName: 'briefcase',
      colorHex: 0xFF0891B2,
      isIncome: true,
    ),
    CategoryItem(
      id: 'freelance',
      name: 'Freelance',
      iconName: 'laptop',
      colorHex: 0xFF6366F1,
      isIncome: true,
    ),
    CategoryItem(
      id: 'investment_return',
      name: 'Investment',
      iconName: 'trending_up',
      colorHex: 0xFF10B981,
      isIncome: true,
    ),
    CategoryItem(
      id: 'other_income',
      name: 'Other',
      iconName: 'plus_circle',
      colorHex: 0xFF64748B,
      isIncome: true,
    ),
  ];

  static const expense = [
    CategoryItem(
      id: 'food',
      name: 'Food',
      iconName: 'utensils',
      colorHex: 0xFFF97316,
      isIncome: false,
    ),
    CategoryItem(
      id: 'housing',
      name: 'Housing',
      iconName: 'home',
      colorHex: 0xFF0D9488,
      isIncome: false,
    ),
    CategoryItem(
      id: 'transport',
      name: 'Transport',
      iconName: 'car',
      colorHex: 0xFF1E40AF,
      isIncome: false,
    ),
    CategoryItem(
      id: 'shopping',
      name: 'Shopping',
      iconName: 'shopping_bag',
      colorHex: 0xFF38BDF8,
      isIncome: false,
    ),
    CategoryItem(
      id: 'bills',
      name: 'Bills',
      iconName: 'receipt',
      colorHex: 0xFF8B5CF6,
      isIncome: false,
    ),
    CategoryItem(
      id: 'health',
      name: 'Health',
      iconName: 'heart_pulse',
      colorHex: 0xFFE11D48,
      isIncome: false,
    ),
    CategoryItem(
      id: 'entertainment',
      name: 'Entertainment',
      iconName: 'gamepad_2',
      colorHex: 0xFFEC4899,
      isIncome: false,
    ),
    CategoryItem(
      id: 'other_expense',
      name: 'Other',
      iconName: 'more_horizontal',
      colorHex: 0xFF64748B,
      isIncome: false,
    ),
  ];

  static CategoryItem? findById(String id) {
    for (final c in [...income, ...expense]) {
      if (c.id == id) return c;
    }
    return null;
  }
}
