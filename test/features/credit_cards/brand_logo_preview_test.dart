@Tags(['preview'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_tokens.dart';
import 'package:mysphere/core/brand/brand_logo.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/constants/app_constants.dart';

/// Renders every brand mark on its own, so a logo that fails to draw shows up
/// here rather than being mistaken for a layout bug on the card face.
///
/// Run with `flutter test --tags preview --update-goldens`.
void main() {
  setUpAll(() async {
    final loader = FontLoader('NotoSans')
      ..addFont(_loadFont('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(_loadFont('assets/fonts/NotoSans-Bold.ttf'));
    await loader.load();
  });

  testWidgets('network marks', (tester) async {
    tester.view.physicalSize = const Size(720, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness(
        // Card faces are always dark, so that is the variant that matters, but
        // both are drawn to catch a broken reverse asset.
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final onDark in [true, false])
              Container(
                width: 720,
                padding: const EdgeInsets.all(AppSpacing.lg),
                color: onDark ? const Color(0xFF1B3A6B) : Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final network in CreditCardNetwork.values)
                      NetworkLogo(network: network, onDark: onDark, scale: 2),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('preview')),
      matchesGoldenFile('../../preview/brand_networks.png'),
    );
  });

  testWidgets('bank marks', (tester) async {
    tester.view.physicalSize = const Size(760, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (final brand in pickerBankBrands)
                Column(
                  children: [
                    BankLogoTile(brand: brand, width: 84, height: 40),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 84,
                      child: Text(
                        brand.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          fontFamily: 'NotoSans',
                          fontSize: 9,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('preview')),
      matchesGoldenFile('../../preview/brand_banks.png'),
    );
  });
}

Widget _harness({required Widget child}) {
  const tokens = AppTokens.dark;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      extensions: const <ThemeExtension<dynamic>>[tokens],
      textTheme: const TextTheme(
        labelSmall: TextStyle(fontFamily: 'NotoSans', fontSize: 11),
        labelMedium: TextStyle(fontFamily: 'NotoSans', fontSize: 12),
      ),
    ),
    home: Scaffold(
      backgroundColor: tokens.background,
      body: RepaintBoundary(key: const ValueKey('preview'), child: child),
    ),
  );
}

Future<ByteData> _loadFont(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(bytes.buffer);
}
