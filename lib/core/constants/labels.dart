import 'package:mysphere/core/constants/app_constants.dart';

String lendKindLabel(LendRecordKind kind) => switch (kind) {
  LendRecordKind.cash => 'Cash',
  LendRecordKind.emi => 'EMI',
  LendRecordKind.cardPurchase => 'Card Purchase',
  LendRecordKind.finance => 'Finance',
};

String lendKindHint(LendRecordKind kind) => switch (kind) {
  LendRecordKind.cash => 'One amount in cash, UPI, or bank.',
  LendRecordKind.emi =>
    'Monthly schedule. Use this when a card swipe is converted to EMI.',
  LendRecordKind.cardPurchase =>
    'One swipe for someone. They owe you the lump sum — no monthly plan.',
  LendRecordKind.finance => 'Interest-based loan with a repayment style.',
};

String lendStatusLabel(LendStatus status) => switch (status) {
  LendStatus.pending => 'Pending',
  LendStatus.partial => 'Partial',
  LendStatus.settled => 'Settled',
};

String lendDirectionFilterLabel(LendDirection direction) => switch (direction) {
  LendDirection.lent => 'Owed to you',
  LendDirection.borrowed => 'You owe',
};

String lendTakenGivenDateLabel(LendDirection direction) => switch (direction) {
  LendDirection.lent => 'Given date',
  LendDirection.borrowed => 'Taken date',
};

String lendTakenGivenOnLabel(LendDirection direction) => switch (direction) {
  LendDirection.lent => 'Given on',
  LendDirection.borrowed => 'Taken on',
};

String financeRepaymentStyleLabel(FinanceRepaymentStyle style) =>
    switch (style) {
      FinanceRepaymentStyle.reducingBalance =>
        'Reducing balance · interest first',
      FinanceRepaymentStyle.interestOnlyThenPrincipal =>
        'Monthly Interest + Principal at End',
      FinanceRepaymentStyle.fullSettlementAtEnd => 'Full Settlement at End',
    };

String investmentTypeLabel(InvestmentType type) => switch (type) {
  InvestmentType.mutualFund => 'Mutual Fund',
  InvestmentType.stock => 'Stock',
  InvestmentType.chitFund => 'Chit Fund',
  InvestmentType.savings => 'Savings',
};

String investmentPlanLabel(InvestmentPlan plan) => switch (plan) {
  InvestmentPlan.oneTime => 'One Time',
  InvestmentPlan.sip => 'SIP',
};

String investmentPlanLabelFor({
  required InvestmentType type,
  required InvestmentPlan plan,
}) {
  if (type == InvestmentType.savings && plan == InvestmentPlan.sip) {
    return 'Monthly';
  }
  return investmentPlanLabel(plan);
}

String savingsPlaceLabel(SavingsPlace place) => switch (place) {
  SavingsPlace.cash => 'Cash in hand',
  SavingsPlace.bank => 'Bank / Post office',
};

String savingsPlaceShortLabel(SavingsPlace place) => switch (place) {
  SavingsPlace.cash => 'Cash',
  SavingsPlace.bank => 'Bank / PO',
};

String savingsMovementLabel(SavingsMovement kind) => switch (kind) {
  SavingsMovement.deposit => 'Add money',
  SavingsMovement.withdraw => 'Withdraw',
  SavingsMovement.setBalance => 'Set balance',
};

String spendFromLabel(SpendFrom source) => switch (source) {
  SpendFrom.salary => 'Salary',
  SpendFrom.savings => 'Savings',
  SpendFrom.passThrough => 'Pass-through',
};

String spendFromHint(SpendFrom source) => switch (source) {
  SpendFrom.salary => 'Uses this month’s available.',
  SpendFrom.savings => 'Comes out of cash / bank / Post Office savings.',
  SpendFrom.passThrough => 'Not your money — Available stays the same.',
};

String sipStatusLabel(SipStatus status) => switch (status) {
  SipStatus.live => 'Live',
  SipStatus.stopped => 'Stopped',
};

String paymentMethodLabel(PaymentMethod method) => switch (method) {
  PaymentMethod.cash => 'Cash',
  PaymentMethod.card => 'Card',
  PaymentMethod.upi => 'UPI',
  PaymentMethod.bankTransfer => 'Bank transfer',
  PaymentMethod.other => 'Other',
};

String creditCardNetworkLabel(CreditCardNetwork network) => switch (network) {
  CreditCardNetwork.visa => 'Visa',
  CreditCardNetwork.mastercard => 'Mastercard',
  CreditCardNetwork.rupay => 'RuPay',
  CreditCardNetwork.amex => 'Amex',
  CreditCardNetwork.other => 'Other',
};

String creditCardActivityLabel(CreditCardActivityType type) => switch (type) {
  CreditCardActivityType.purchase => 'Purchase',
  CreditCardActivityType.payment => 'Payment',
  CreditCardActivityType.cashDraw => 'Cash / Rent draw',
  CreditCardActivityType.charge => 'Charges & tax',
  CreditCardActivityType.adjustment => 'Adjustment',
};

const popularCreditBanks = [
  'SBI',
  'HDFC',
  'Axis',
  'ICICI',
  'Kotak',
  'Yes Bank',
  'IDFC First',
  'Amex',
  'Other',
];
