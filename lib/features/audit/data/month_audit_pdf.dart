import 'package:intl/intl.dart';
import 'package:mysphere/core/pdf/app_pdf_theme.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/features/audit/domain/month_audit.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class MonthAuditPdf {
  MonthAuditPdf({required this.audit, required this.formatMoney});

  final MonthAudit audit;
  final String Function(double amount) formatMoney;

  Future<List<int>> build() async {
    final fonts = await AppPdfTheme.load();
    final doc = pw.Document(
      title: '${_monthName(audit.month)} ${audit.month.year} month-end audit',
      author: 'My Sphere',
      theme: fonts.data,
    );
    final date = DateFormat('d MMM yyyy');
    final dateTime = DateFormat('d MMM yyyy, h:mm a');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 40, 36, 40),
        header: (context) => _header(fonts),
        footer: (context) => _footer(fonts, context),
        build: (context) => [
          pw.Text(
            'MONTH-END AUDIT',
            style: fonts.text(
              size: 9,
              heavy: true,
              color: AppPdfTheme.teal,
              letterSpacing: 1.2,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            '${_monthName(audit.month)} ${audit.month.year}',
            style: fonts.text(size: 22, heavy: true),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Period ${date.format(audit.periodStart)} – ${date.format(audit.closesOn)}  ·  Closes ${date.format(audit.closesOn)}',
            style: fonts.text(size: 10, color: AppPdfTheme.muted),
          ),
          pw.Text(
            '${audit.ownerName.isEmpty ? 'My Sphere' : audit.ownerName}  ·  Generated ${dateTime.format(audit.generatedAt)}  ·  ${audit.currencyCode}',
            style: fonts.text(size: 9, color: AppPdfTheme.muted),
          ),
          if (!audit.isClosed) ...[
            pw.SizedBox(height: 10),
            _banner(
              fonts,
              'Month not closed yet. This is a live snapshot. Official close date is ${AppDateUtils.lastDayLabel(audit.month)}.',
            ),
          ],
          pw.SizedBox(height: 18),
          _sectionTitle(fonts, 'Cashflow'),
          pw.SizedBox(height: 8),
          _kpiRow(fonts),
          pw.SizedBox(height: 14),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _kvCard(fonts, 'In', [
                  ...audit.incomeLines.map((l) => (l.label, l.amount)),
                  ('Total income', audit.totalIncome),
                ]),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _kvCard(fonts, 'Out', [
                  ...audit.outflowLines.map((l) => (l.label, l.amount)),
                  ('Total outflow', audit.totalOutflow),
                ]),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          _sectionTitle(fonts, 'Split — owed to me / I owe'),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: _statChip(
                  fonts,
                  'Still owed to me',
                  formatMoney(audit.owedToMe),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _statChip(fonts, 'I still owe', formatMoney(audit.iOwe)),
              ),
            ],
          ),
          if (audit.owedToMeLines.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _table(
              fonts,
              headers: const ['Owed to me', 'Remaining', 'Detail'],
              rows: [
                for (final l in audit.owedToMeLines)
                  [l.label, formatMoney(l.amount), l.detail ?? ''],
              ],
            ),
          ],
          if (audit.iOweLines.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _table(
              fonts,
              headers: const ['I owe', 'Remaining', 'Detail'],
              rows: [
                for (final l in audit.iOweLines)
                  [l.label, formatMoney(l.amount), l.detail ?? ''],
              ],
            ),
          ],
          if (audit.settledLines.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _table(
              fonts,
              headers: const ['Settled this month', 'Amount', 'How'],
              rows: [
                for (final l in audit.settledLines)
                  [l.label, formatMoney(l.amount), l.detail ?? ''],
              ],
            ),
          ],
          pw.SizedBox(height: 18),
          _sectionTitle(fonts, 'Cards'),
          pw.SizedBox(height: 8),
          if (audit.cardLines.isEmpty)
            pw.Text(
              'No cards on file.',
              style: fonts.text(size: 10, color: AppPdfTheme.muted),
            )
          else
            _table(
              fonts,
              headers: const ['Card', 'Outstanding', 'Note'],
              rows: [
                for (final l in audit.cardLines)
                  [l.label, formatMoney(l.amount), l.detail ?? ''],
              ],
            ),
          if (audit.billPayLines.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _table(
              fonts,
              headers: const ['Card bills paid', 'Amount', 'Note'],
              rows: [
                for (final l in audit.billPayLines)
                  [l.label, formatMoney(l.amount), l.detail ?? ''],
              ],
            ),
          ],
          if (audit.cashDrawLines.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _table(
              fonts,
              headers: const ['Cash taken from cards', 'To bank', 'Note'],
              rows: [
                for (final l in audit.cashDrawLines)
                  [l.label, formatMoney(l.amount), l.detail ?? ''],
              ],
            ),
          ],
          pw.SizedBox(height: 18),
          _sectionTitle(fonts, 'Transactions — In and Out'),
          pw.SizedBox(height: 8),
          if (audit.transactions.isEmpty)
            pw.Text(
              'No transactions this month.',
              style: fonts.text(size: 10, color: AppPdfTheme.muted),
            )
          else
            _table(
              fonts,
              headers: const [
                'Date',
                'Title',
                'Mode',
                'Dir',
                'Amount',
                'Bucket',
              ],
              rows: [
                for (final t in audit.transactions)
                  [
                    date.format(t.date),
                    t.title,
                    t.method,
                    t.isIncome ? 'In' : 'Out',
                    formatMoney(t.amount),
                    t.bucket,
                  ],
              ],
            ),
          if (audit.notes.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _sectionTitle(fonts, 'Notes'),
            pw.SizedBox(height: 6),
            for (final note in audit.notes)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('•  ', style: fonts.text(size: 10)),
                    pw.Expanded(
                      child: pw.Text(
                        note,
                        style: fonts.text(size: 10, lineSpacing: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _header(AppPdfTheme fonts) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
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
            'Month-end audit',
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
            'Closes ${AppDateUtils.lastDayLabel(audit.month)}',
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

  pw.Widget _kpiRow(AppPdfTheme fonts) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _statChip(fonts, 'Income', formatMoney(audit.totalIncome)),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _statChip(fonts, 'Outflow', formatMoney(audit.totalOutflow)),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _statChip(fonts, 'Available', formatMoney(audit.available)),
        ),
      ],
    );
  }

  pw.Widget _statChip(AppPdfTheme fonts, String label, String value) {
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
          pw.Text(value, style: fonts.text(size: 12, heavy: true)),
        ],
      ),
    );
  }

  pw.Widget _kvCard(
    AppPdfTheme fonts,
    String title,
    List<(String, double)> rows,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: AppPdfTheme.line, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: fonts.text(size: 10, heavy: true)),
          pw.SizedBox(height: 6),
          for (var i = 0; i < rows.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      rows[i].$1,
                      style: fonts.text(size: 9, heavy: i == rows.length - 1),
                    ),
                  ),
                  pw.Text(
                    formatMoney(rows[i].$2),
                    style: fonts.text(size: 9, heavy: i == rows.length - 1),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(AppPdfTheme fonts, String text) {
    return pw.Text(text, style: fonts.text(size: 12, heavy: true));
  }

  pw.Widget _banner(AppPdfTheme fonts, String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFFFF7ED),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(text, style: fonts.text(size: 9)),
    );
  }

  pw.Widget _table(
    AppPdfTheme fonts, {
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: fonts.text(size: 8, heavy: true),
      cellStyle: fonts.text(size: 8),
      headerDecoration: const pw.BoxDecoration(color: AppPdfTheme.wash),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      border: pw.TableBorder.all(color: AppPdfTheme.line, width: 0.4),
    );
  }

  String _monthName(DateTime date) => DateFormat('MMMM').format(date);
}
