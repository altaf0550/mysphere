import 'package:intl/intl.dart';
import 'package:mysphere/core/pdf/app_pdf_theme.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/reports/domain/month_statement.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class MonthStatementPdf {
  MonthStatementPdf({required this.statement, required this.formatMoney});

  final MonthStatement statement;
  final String Function(double amount) formatMoney;

  Future<List<int>> build() async {
    final fonts = await AppPdfTheme.load();
    final doc = pw.Document(
      title: '${_monthName(statement.month)} ${statement.month.year} statement',
      author: 'My Sphere',
      theme: fonts.data,
    );
    final date = DateFormat('dd MMM yyyy');
    final dateTime = DateFormat('d MMM yyyy, h:mm a');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 36, 32, 36),
        header: (context) => _header(fonts),
        footer: (context) => _footer(fonts, context),
        build: (context) => [
          pw.Text(
            'ACCOUNT STATEMENT',
            style: fonts.text(
              size: 9,
              heavy: true,
              color: AppPdfTheme.teal,
              letterSpacing: 1.2,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            '${_monthName(statement.month)} ${statement.month.year}',
            style: fonts.text(size: 22, heavy: true),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Period ${date.format(statement.periodStart)} to ${date.format(statement.periodEnd)}',
            style: fonts.text(size: 10, color: AppPdfTheme.muted),
          ),
          pw.Text(
            '${statement.ownerName.isEmpty ? 'My Sphere' : statement.ownerName}  ·  Generated ${dateTime.format(statement.generatedAt)}  ·  ${statement.currencyCode}',
            style: fonts.text(size: 9, color: AppPdfTheme.muted),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              pw.Expanded(
                child: _stat(
                  fonts,
                  'Credits',
                  formatMoney(statement.totalCredit),
                  AppPdfTheme.credit,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _stat(
                  fonts,
                  'Debits',
                  formatMoney(statement.totalDebit),
                  AppPdfTheme.debit,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _stat(
                  fonts,
                  'Closing balance',
                  formatMoney(statement.closingBalance),
                  statement.closingBalance >= 0
                      ? AppPdfTheme.credit
                      : AppPdfTheme.debit,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          if (statement.lines.isEmpty)
            pw.Text(
              'No transactions from ${date.format(statement.periodStart)} to ${date.format(statement.periodEnd)}.',
              style: fonts.text(size: 10, color: AppPdfTheme.muted),
            )
          else ...[
            _ledgerTable(fonts, date),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 8,
              ),
              decoration: const pw.BoxDecoration(
                color: AppPdfTheme.wash,
                border: pw.Border(
                  top: pw.BorderSide(color: AppPdfTheme.line, width: 0.8),
                  bottom: pw.BorderSide(color: AppPdfTheme.line, width: 0.8),
                ),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 5,
                    child: pw.Text(
                      'Totals · ${statement.lines.length} entries',
                      style: fonts.text(size: 8, heavy: true),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      formatMoney(statement.totalCredit),
                      textAlign: pw.TextAlign.right,
                      style: fonts.text(
                        size: 8,
                        heavy: true,
                        color: AppPdfTheme.credit,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      formatMoney(statement.totalDebit),
                      textAlign: pw.TextAlign.right,
                      style: fonts.text(
                        size: 8,
                        heavy: true,
                        color: AppPdfTheme.debit,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      formatMoney(statement.closingBalance),
                      textAlign: pw.TextAlign.right,
                      style: fonts.text(size: 8, heavy: true),
                    ),
                  ),
                ],
              ),
            ),
          ],
          pw.SizedBox(height: 12),
          pw.Text(
            'Balance is a running total of this month’s credits and debits. It is not your bank account balance.',
            style: fonts.text(
              size: 8,
              color: AppPdfTheme.muted,
              lineSpacing: 1.3,
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _header(AppPdfTheme fonts) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: AppPdfTheme.line, width: 0.6),
        ),
      ),
      child: pw.Row(
        children: [
          pw.Text(
            'My Sphere',
            style: fonts.text(size: 11, heavy: true, color: AppPdfTheme.teal),
          ),
          pw.Spacer(),
          pw.Text(
            'Account statement',
            style: fonts.text(size: 10, color: AppPdfTheme.muted),
          ),
        ],
      ),
    );
  }

  pw.Widget _footer(AppPdfTheme fonts, pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: AppPdfTheme.line, width: 0.6),
        ),
      ),
      child: pw.Row(
        children: [
          pw.Text(
            'Closes ${AppDateUtils.lastDayLabel(statement.month)}',
            style: fonts.text(size: 8, color: AppPdfTheme.muted),
          ),
          pw.Spacer(),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: fonts.text(size: 8, color: AppPdfTheme.muted),
          ),
        ],
      ),
    );
  }

  pw.Widget _stat(
    AppPdfTheme fonts,
    String label,
    String value,
    PdfColor valueColor,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: AppPdfTheme.wash,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: AppPdfTheme.line, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: fonts.text(size: 8, color: AppPdfTheme.muted)),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: fonts.text(size: 11, heavy: true, color: valueColor),
          ),
        ],
      ),
    );
  }

  pw.Widget _ledgerTable(AppPdfTheme fonts, DateFormat date) {
    return pw.Table(
      border: pw.TableBorder.all(color: AppPdfTheme.line, width: 0.4),
      columnWidths: const {
        0: pw.FlexColumnWidth(1.6),
        1: pw.FlexColumnWidth(3.2),
        2: pw.FlexColumnWidth(1.3),
        3: pw.FlexColumnWidth(1.7),
        4: pw.FlexColumnWidth(1.7),
        5: pw.FlexColumnWidth(1.8),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: AppPdfTheme.wash),
          children: [
            _th(fonts, 'Date'),
            _th(fonts, 'Particulars'),
            _th(fonts, 'Mode'),
            _th(fonts, 'Credit', align: pw.TextAlign.right),
            _th(fonts, 'Debit', align: pw.TextAlign.right),
            _th(fonts, 'Balance', align: pw.TextAlign.right),
          ],
        ),
        for (var i = 0; i < statement.lines.length; i++)
          pw.TableRow(
            decoration: pw.BoxDecoration(
              color: i.isOdd ? AppPdfTheme.wash : PdfColors.white,
            ),
            children: [
              _td(fonts, date.format(statement.lines[i].date)),
              _td(fonts, statement.lines[i].title),
              _td(fonts, statement.lines[i].method),
              _td(
                fonts,
                statement.lines[i].credit > 0
                    ? formatMoney(statement.lines[i].credit)
                    : '—',
                align: pw.TextAlign.right,
                color: statement.lines[i].credit > 0
                    ? AppPdfTheme.credit
                    : AppPdfTheme.muted,
              ),
              _td(
                fonts,
                statement.lines[i].debit > 0
                    ? formatMoney(statement.lines[i].debit)
                    : '—',
                align: pw.TextAlign.right,
                color: statement.lines[i].debit > 0
                    ? AppPdfTheme.debit
                    : AppPdfTheme.muted,
              ),
              _td(
                fonts,
                formatMoney(statement.lines[i].balance),
                align: pw.TextAlign.right,
                heavy: true,
              ),
            ],
          ),
      ],
    );
  }

  pw.Widget _th(
    AppPdfTheme fonts,
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: fonts.text(size: 8, heavy: true),
      ),
    );
  }

  pw.Widget _td(
    AppPdfTheme fonts,
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor color = AppPdfTheme.ink,
    bool heavy = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        textAlign: align,
        style: fonts.text(size: 8, heavy: heavy, color: color),
      ),
    );
  }

  String _monthName(DateTime date) => DateFormat('MMMM').format(date);
}
