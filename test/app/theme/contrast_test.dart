import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/app/theme/app_breakpoints.dart';
import 'package:mysphere/app/theme/app_colors.dart';

/// Contrast is a contract, not a taste. These tests fail if a semantic colour
/// is changed to one that body text or a control outline can no longer meet.
void main() {
  group('WCAG AA contrast', () {
    test(
      'light-mode text colours clear 4.5:1 against surface and background',
      () {
        const pairs = [
          (AppColors.lightTextPrimary, 'textPrimary'),
          (AppColors.lightTextSecondary, 'textSecondary'),
          (AppColors.lightInflow, 'inflow'),
          (AppColors.lightOutflow, 'outflow'),
          (AppColors.lightEmi, 'emi'),
          (AppColors.lightWarning, 'warning'),
          (AppColors.lightPortfolio, 'portfolio'),
          (AppColors.lightCardPurchase, 'cardPurchase'),
        ];
        for (final (color, name) in pairs) {
          expect(
            _contrast(color, AppColors.lightSurface),
            greaterThanOrEqualTo(4.5),
            reason: 'light $name vs surface',
          );
          expect(
            _contrast(color, AppColors.lightBackground),
            greaterThanOrEqualTo(4.5),
            reason: 'light $name vs background',
          );
        }
      },
    );

    test(
      'dark-mode text colours clear 4.5:1 against surface and background',
      () {
        const pairs = [
          (AppColors.darkTextPrimary, 'textPrimary'),
          (AppColors.darkTextSecondary, 'textSecondary'),
          (AppColors.darkInflow, 'inflow'),
          (AppColors.darkOutflow, 'outflow'),
          (AppColors.darkEmi, 'emi'),
          (AppColors.darkWarning, 'warning'),
          (AppColors.darkPortfolio, 'portfolio'),
          (AppColors.darkCardPurchase, 'cardPurchase'),
        ];
        for (final (color, name) in pairs) {
          expect(
            _contrast(color, AppColors.darkSurface),
            greaterThanOrEqualTo(4.5),
            reason: 'dark $name vs surface',
          );
          expect(
            _contrast(color, AppColors.darkBackground),
            greaterThanOrEqualTo(4.5),
            reason: 'dark $name vs background',
          );
        }
      },
    );

    test('control borders clear 3:1 against their adjacent surface', () {
      expect(
        _contrast(AppColors.lightControlBorder, AppColors.lightSurface),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _contrast(AppColors.darkControlBorder, AppColors.darkSurface),
        greaterThanOrEqualTo(3.0),
      );
    });
  });

  group('AppBreakpoints', () {
    test('classifies compact, medium and expanded', () {
      expect(AppBreakpoints.classify(390), AppWindowClass.compact);
      expect(AppBreakpoints.classify(600), AppWindowClass.medium);
      expect(AppBreakpoints.classify(839), AppWindowClass.medium);
      expect(AppBreakpoints.classify(840), AppWindowClass.expanded);
    });

    test('grid columns scale with width', () {
      expect(AppBreakpoints.gridColumnsFor(AppWindowClass.compact), 2);
      expect(AppBreakpoints.gridColumnsFor(AppWindowClass.medium), 3);
      expect(AppBreakpoints.gridColumnsFor(AppWindowClass.expanded), 4);
    });
  });
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

double _luminance(Color c) {
  double channel(double v) {
    return v <= 0.04045
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}
