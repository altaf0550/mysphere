import 'package:mysphere/core/constants/app_constants.dart';

String lendKindLabel(LendRecordKind kind) => switch (kind) {
      LendRecordKind.cash => 'Cash',
      LendRecordKind.emi => 'EMI',
      LendRecordKind.cardPurchase => 'Card Purchase',
    };

String investmentTypeLabel(InvestmentType type) => switch (type) {
      InvestmentType.mutualFund => 'Mutual Fund',
      InvestmentType.stock => 'Stock',
      InvestmentType.chitFund => 'Chit Fund',
    };
