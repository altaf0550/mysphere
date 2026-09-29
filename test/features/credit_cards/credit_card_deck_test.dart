import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/app/theme/app_theme.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_deck.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_plastic.dart';

void main() {
  final money = CurrencyFormatter(AppCurrencies.all.first);

  CreditCardView view(String id, String bank) {
    final now = DateTime(2026, 9, 8);
    return CreditCardView(
      card: CreditCard(
        uuid: id,
        bankName: bank,
        network: CreditCardNetwork.visa,
        lastSixDigits: '123456',
        creditLimit: 200000,
        statementDay: 3,
        dueDay: 22,
        outstandingBalance: 40000,
        statementDueAmount: 12000,
        updatedAt: now,
        createdAt: now,
      ),
      effectiveLimit: 200000,
      groupOutstanding: 40000,
    );
  }

  testWidgets('swiping the stack does not throw', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(AppConstants.defaultFont),
        home: Scaffold(
          body: CreditCardDeck(
            views: [
              view('a', 'HDFC Bank'),
              view('b', 'ICICI Bank'),
              view('c', 'SBI'),
            ],
            money: money,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.drag(
      find.byType(CreditCardPlastic).last,
      const Offset(-180, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(find.text('2 / 3'), findsOneWidget);
  });
}
