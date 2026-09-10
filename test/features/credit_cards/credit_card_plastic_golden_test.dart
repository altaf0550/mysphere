import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/app/theme/app_theme.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_plastic.dart';

/// Renders the card plastic so its layout can be reviewed, and asserts the
/// things that are easy to break without noticing: overflow, and that the
/// brand logos actually resolve to loadable assets.
void main() {
  final money = CurrencyFormatter(AppCurrencies.all.first);

  CreditCard card({
    required String bank,
    required CreditCardNetwork network,
    String? nickname,
    double limit = 250000,
    double outstanding = 82500,
    double due = 21400,
  }) {
    final now = DateTime(2026, 9, 8);
    return CreditCard(
      uuid: 'card-$bank',
      bankName: bank,
      network: network,
      lastSixDigits: '123456',
      nickname: nickname,
      creditLimit: limit,
      statementDay: 3,
      dueDay: 22,
      outstandingBalance: outstanding,
      statementDueAmount: due,
      updatedAt: now,
      createdAt: now,
    );
  }

  CreditCardView viewFor(CreditCard c) => CreditCardView(
    card: c,
    effectiveLimit: c.creditLimit,
    groupOutstanding: c.outstandingBalance,
  );

  Widget harness({
    required Brightness brightness,
    required List<CreditCard> cards,
  }) {
    final theme = brightness == Brightness.dark
        ? AppTheme.dark(AppConstants.defaultFont)
        : AppTheme.light(AppConstants.defaultFont);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final c in cards)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: CreditCardPlastic(
                    view: viewFor(c),
                    money: money,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  final sampleCards = [
    card(
      bank: 'HDFC Bank',
      network: CreditCardNetwork.visa,
      nickname: 'HDFC Regalia',
    ),
    card(
      bank: 'ICICI Bank',
      network: CreditCardNetwork.mastercard,
      outstanding: 190000,
    ),
    card(bank: 'State Bank of India', network: CreditCardNetwork.rupay),
    card(
      bank: 'Saraswat Co-operative Bank',
      network: CreditCardNetwork.amex,
      outstanding: 240000,
    ),
  ];

  for (final brightness in Brightness.values) {
    testWidgets(
      'card plastic renders without overflow: ${brightness.name}',
      (tester) async {
        tester.view.physicalSize = const Size(390 * 3, 1800 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          harness(brightness: brightness, cards: sampleCards),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a very long nickname does not overflow the card face', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      harness(
        brightness: Brightness.light,
        cards: [
          card(
            bank: 'Standard Chartered',
            network: CreditCardNetwork.visa,
            nickname:
                'My Extremely Long Card Nickname That Should Be Truncated',
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the ID-1 face does not overflow in a list', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(AppConstants.defaultFont),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              CreditCardPlastic(
                view: viewFor(sampleCards.first),
                money: money,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('renders at a large text scale without overflow', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: harness(
          brightness: Brightness.light,
          cards: [sampleCards.first],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
