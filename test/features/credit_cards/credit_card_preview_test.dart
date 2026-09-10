@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_tokens.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_currencies.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/features/credit_cards/domain/entities/credit_card.dart';
import 'package:mysphere/features/credit_cards/presentation/widgets/credit_card_plastic.dart';

/// Renders the card plastic to PNG so the design can actually be looked at.
///
/// Run with `flutter test --tags preview` to refresh the images in
/// `test/preview/`. These are review artefacts, not golden assertions: they are
/// written straight to disk at 3x so logos and hairlines are legible when
/// zoomed, and nothing fails if they change. Tagged so a normal `flutter test`
/// run skips them.
/// Logical width of the phone the sheet is laid out for.
const _phoneWidth = 390.0;

/// Tall enough for every card in [cards] plus padding and the docked stats.
const _sheetHeight = 1880.0;

/// Height of a single-card preview (face + stats strip).
const _cardHeight = 400.0;

/// Paint-time magnification, purely so the PNGs are legible when zoomed.
const _zoom = 2.0;

void main() {
  setUpAll(() async {
    final loader = FontLoader('NotoSans')
      ..addFont(_loadFont('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(_loadFont('assets/fonts/NotoSans-Bold.ttf'));
    await loader.load();
  });

  final money = CurrencyFormatter(AppCurrencies.all.first);
  final now = DateTime(2026, 9, 8);

  CreditCard card({
    required String bank,
    required CreditCardNetwork network,
    String? nickname,
    double limit = 250000,
    double outstanding = 82500,
    double due = 21400,
  }) {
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

  final cards = [
    card(
      bank: 'HDFC Bank',
      network: CreditCardNetwork.visa,
      nickname: 'HDFC Regalia',
    ),
    card(
      bank: 'ICICI Bank',
      network: CreditCardNetwork.mastercard,
      outstanding: 196000,
    ),
    card(bank: 'State Bank of India', network: CreditCardNetwork.rupay),
    card(
      bank: 'Axis Bank',
      network: CreditCardNetwork.amex,
      nickname: 'Axis Magnus',
      outstanding: 238000,
    ),
    card(
      bank: 'Saraswat Co-operative Bank',
      network: CreditCardNetwork.other,
      outstanding: 12500,
    ),
  ];

  /// Wraps preview content in the app background and a paint-time zoom, so the
  /// PNG is legible when zoomed without lying about layout width.
  Widget harness({
    required Brightness brightness,
    required double height,
    required Widget child,
  }) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: previewTheme(brightness),
      home: Scaffold(
        body: RepaintBoundary(
          key: const ValueKey('preview'),
          // Laid out at phone width, then painted into a canvas [_zoom] times
          // larger. Scaling at paint time rather than widening the layout keeps
          // every size honest while rasterising text and logos at a resolution
          // worth inspecting.
          child: SizedBox(
            width: _phoneWidth * _zoom,
            height: height * _zoom,
            child: FittedBox(
              fit: BoxFit.fill,
              child: ColoredBox(
                color: AppTokens.of(brightness).background,
                child: SizedBox(
                  width: _phoneWidth,
                  height: height,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // The full sheet, for judging rhythm and how the cards sit together.
  for (final brightness in Brightness.values) {
    final name = brightness.name;

    testWidgets('sheet $name', (tester) async {
      tester.view.physicalSize = Size(
        _phoneWidth * _zoom,
        _sheetHeight * _zoom,
      );
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        harness(
          brightness: brightness,
          height: _sheetHeight,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final c in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: CreditCardPlastic(
                      view: CreditCardView(
                        card: c,
                        effectiveLimit: c.creditLimit,
                        groupOutstanding: c.outstandingBalance,
                      ),
                      money: money,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(const ValueKey('preview')),
        matchesGoldenFile('../../preview/sheet_$name.png'),
      );
    });
  }

  // One card per file, for checking logo legibility and alignment up close.
  for (final (index, card) in cards.indexed) {
    final slug = card.bankName.toLowerCase().split(' ').first;

    testWidgets('card $index $slug', (tester) async {
      tester.view.physicalSize = const Size(
        _phoneWidth * _zoom,
        _cardHeight * _zoom,
      );
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        harness(
          brightness: Brightness.dark,
          height: _cardHeight,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: CreditCardPlastic(
              view: CreditCardView(
                card: card,
                effectiveLimit: card.creditLimit,
                groupOutstanding: card.outstandingBalance,
              ),
              money: money,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(const ValueKey('preview')),
        matchesGoldenFile('../../preview/card_${index}_$slug.png'),
      );
    });
  }
}

/// The app's theme, rebuilt without `google_fonts`.
///
/// `AppTheme` resolves its type through `google_fonts`, which needs the network
/// and throws under a test harness. This mirrors the real type scale from
/// `typography.dart` — same sizes, weights, line heights and letter spacing —
/// on the bundled Noto Sans, and carries the real [AppTokens], so the preview
/// reflects actual spacing and colour even though the typeface differs.
ThemeData previewTheme(Brightness brightness) {
  final tokens = AppTokens.of(brightness);

  TextStyle s(
    double size,
    FontWeight weight, {
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'NotoSans',
      fontSize: size,
      fontWeight: weight,
      height: height != null ? height / size : null,
      letterSpacing: letterSpacing,
      color: tokens.textPrimary,
    );
  }

  final textTheme = TextTheme(
    displayLarge: s(40, FontWeight.w700, height: 48, letterSpacing: -0.8),
    displayMedium: s(32, FontWeight.w600, height: 40, letterSpacing: -0.32),
    displaySmall: s(24, FontWeight.w600, height: 32),
    headlineLarge: s(24, FontWeight.w600, height: 32),
    headlineMedium: s(20, FontWeight.w600, height: 28),
    headlineSmall: s(18, FontWeight.w600, height: 24),
    titleLarge: s(18, FontWeight.w600, height: 24),
    titleMedium: s(16, FontWeight.w600, height: 22),
    titleSmall: s(14, FontWeight.w600, height: 20),
    bodyLarge: s(16, FontWeight.w400, height: 24),
    bodyMedium: s(14, FontWeight.w400, height: 20),
    bodySmall: s(12, FontWeight.w400, height: 16),
    labelLarge: s(14, FontWeight.w600, height: 20),
    labelMedium: s(12, FontWeight.w700, height: 16, letterSpacing: 0.6),
    labelSmall: s(11, FontWeight.w600, height: 14, letterSpacing: 0.5),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: tokens.background,
    extensions: <ThemeExtension<dynamic>>[tokens],
    textTheme: textTheme,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: tokens.inflow,
      onPrimary: Colors.white,
      secondary: tokens.outflow,
      onSecondary: Colors.white,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      error: tokens.outflow,
      onError: Colors.white,
    ),
  );
}

Future<ByteData> _loadFont(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(bytes.buffer);
}
