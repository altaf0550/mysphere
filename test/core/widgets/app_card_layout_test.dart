import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_tokens.dart';
import 'package:mysphere/core/widgets/app_card.dart';

Widget _harness({required Widget child, Brightness brightness = Brightness.dark}) {
  return MaterialApp(
    theme: ThemeData(
      brightness: brightness,
      extensions: [AppTokens.of(brightness)],
    ),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('nested ListTile inside AppCard does not assert', (tester) async {
    await tester.pumpWidget(
      _harness(
        child: AppCard(
          radius: AppRadius.xxl,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Split & Lend Tracker'),
            onTap: () {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(ListTile), findsOneWidget);
  });

  testWidgets('stretched overview row lays out inside a ListView', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        child: ListView(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: const Text('Outstanding'),
                    ),
                  ),
                  AppGap.hSm,
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: const Text('Available'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Outstanding'), findsOneWidget);
  });
}
