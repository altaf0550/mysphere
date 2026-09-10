import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:xml/xml.dart';
import 'package:yaml/yaml.dart';

/// A malformed logo renders as nothing at all — `flutter_svg` swallows the
/// parse failure — so a broken asset looks exactly like a layout bug on the
/// card face. These tests catch it at the source instead.
void main() {
  final assetFiles = Directory('assets/brands')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.svg'))
      .toList();

  test('brand asset directory is not empty', () {
    expect(assetFiles, isNotEmpty);
  });

  group('every brand SVG', () {
    for (final file in assetFiles) {
      test('${file.path} is well-formed and drawable', () {
        final source = file.readAsStringSync();

        // Well-formed XML. The specific failure this guards against is an
        // attribute written after a self-closing slash, which a naive
        // find-and-replace produces and which kills the whole document.
        expect(
          () => XmlDocument.parse(source),
          returnsNormally,
          reason: 'malformed XML',
        );

        // `flutter_svg` needs a viewBox to know the intrinsic aspect ratio;
        // without one the mark collapses or fills its parent.
        expect(
          source,
          contains('viewBox='),
          reason: 'missing viewBox, so the mark has no intrinsic size',
        );

        // Features flutter_svg does not support. Any of these means the mark
        // will render partially or not at all.
        for (final unsupported in ['<text', '<image', '<style', '<use ']) {
          expect(
            source,
            isNot(contains(unsupported)),
            reason: '$unsupported is not supported by flutter_svg',
          );
        }
      });
    }
  });

  test('every asset referenced by a brand exists on disk', () {
    final referenced = <String?>{
      for (final network in CreditCardNetwork.values) ...{
        networkBrandFor(network).assetFor(onDark: true),
        networkBrandFor(network).assetFor(onDark: false),
      },
      for (final bank in pickerBankBrands) bank.logoAsset,
    }.nonNulls;

    expect(referenced, isNotEmpty);
    for (final asset in referenced) {
      expect(File(asset).existsSync(), isTrue, reason: '$asset is missing');
    }
  });

  test('every brand asset directory is declared in pubspec', () {
    final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync()) as Map;
    final declared = ((pubspec['flutter'] as Map)['assets'] as List)
        .cast<String>()
        .toSet();

    final directories = assetFiles.map((f) => '${f.parent.path}/').toSet();

    for (final directory in directories) {
      expect(
        declared,
        contains(directory),
        reason: '$directory holds assets but is not in pubspec.yaml',
      );
    }
  });

  test('reverse variants differ from their light counterparts', () {
    // A reverse variant that is byte-identical to the light one is a sign the
    // knock-out step was skipped, which reads as an invisible logo on a card.
    for (final network in CreditCardNetwork.values) {
      final brand = networkBrandFor(network);
      final onLight = brand.assetFor(onDark: false);
      final onDark = brand.assetFor(onDark: true);
      if (onLight == null || onDark == null || onLight == onDark) continue;

      expect(
        File(onDark).readAsStringSync(),
        isNot(File(onLight).readAsStringSync()),
        reason: '${brand.label} has a separate reverse asset with no changes',
      );
    }
  });
}
