import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Unicode-capable fonts for PDFs. Built-in Helvetica cannot draw ₹, ·, or dashes.
class AppPdfTheme {
  AppPdfTheme._({required this.base, required this.bold});

  final pw.Font base;
  final pw.Font bold;

  static AppPdfTheme? _cached;

  static Future<AppPdfTheme> load() async {
    final existing = _cached;
    if (existing != null) return existing;
    final regular = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
    final theme = AppPdfTheme._(
      base: pw.Font.ttf(regular),
      bold: pw.Font.ttf(boldData),
    );
    _cached = theme;
    return theme;
  }

  pw.ThemeData get data => pw.ThemeData.withFont(
        base: base,
        bold: bold,
        italic: base,
        boldItalic: bold,
      );

  pw.TextStyle text({
    double size = 10,
    bool heavy = false,
    PdfColor color = _ink,
    double? letterSpacing,
    double? lineSpacing,
  }) {
    return pw.TextStyle(
      font: heavy ? bold : base,
      fontSize: size,
      fontWeight: heavy ? pw.FontWeight.bold : pw.FontWeight.normal,
      color: color,
      letterSpacing: letterSpacing,
      lineSpacing: lineSpacing,
    );
  }

  static const ink = _ink;
  static const muted = _muted;
  static const teal = _teal;
  static const line = _line;
  static const wash = _wash;
  static const credit = PdfColor.fromInt(0xFF0F766E);
  static const debit = PdfColor.fromInt(0xFFB91C1C);
}

const _ink = PdfColor.fromInt(0xFF0F172A);
const _muted = PdfColor.fromInt(0xFF64748B);
const _teal = PdfColor.fromInt(0xFF0D9488);
const _line = PdfColor.fromInt(0xFFE2E8F0);
const _wash = PdfColor.fromInt(0xFFF1F5F9);
