import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/domain/money_formatter.dart';
import '../domain/entities/invoice.dart';
import '../domain/entities/shop_profile.dart';
import '../domain/services/amount_in_words.dart';
import '../domain/services/invoice_document_generator.dart';

final class PdfInvoiceGenerator implements InvoiceDocumentGenerator {
  const PdfInvoiceGenerator({
    required AmountInWords amountInWords,
    MoneyFormatter money = const MoneyFormatter(),
  })  : _amountInWords = amountInWords,
        _money = money;

  static const _green = PdfColor.fromInt(0xFF0B6B3A);

  final AmountInWords _amountInWords;
  final MoneyFormatter _money;

  @override
  Future<Uint8List> generate(Invoice invoice, ShopProfile shop) async {
    // Cairo supports French and Arabic. Fonts are downloaded once and cached.
    final theme = pw.ThemeData.withFont(
      base: await PdfGoogleFonts.cairoRegular(),
      bold: await PdfGoogleFonts.cairoBold(),
    );

    final document = pw.Document(theme: theme);
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          _header(invoice, shop),
          pw.SizedBox(height: 20),
          pw.Text('Client : ${invoice.customerName}'),
          pw.SizedBox(height: 12),
          _linesTable(invoice),
          pw.SizedBox(height: 12),
          _totals(invoice),
          pw.SizedBox(height: 16),
          pw.Text(
            'Arrêtée la présente facture à la somme de : '
            '${_amountInWords.convert(invoice.totalTtc)}.',
            style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
          ),
          if (!invoice.isFullyPaid && invoice.dueDate != null) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Reste à payer avant le ${DateFormat('dd/MM/yyyy').format(invoice.dueDate!)}.',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
        ],
        footer: (_) => pw.Text(
          shop.legalLine,
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        ),
      ),
    );
    return document.save();
  }

  pw.Widget _header(Invoice invoice, ShopProfile shop) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(shop.name, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.Text(shop.address, style: const pw.TextStyle(fontSize: 10)),
            pw.Text('Tél : ${shop.phone}', style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('FACTURE', style: pw.TextStyle(fontSize: 16, color: _green, fontWeight: pw.FontWeight.bold)),
            pw.Text('N° ${invoice.number}'),
            pw.Text(DateFormat('dd/MM/yyyy').format(invoice.issuedAt)),
          ],
        ),
      ],
    );
  }

  pw.Widget _linesTable(Invoice invoice) {
    return pw.TableHelper.fromTextArray(
      headers: const ['Désignation', 'Qté', 'P.U. HT', 'TVA', 'Montant HT'],
      data: [
        for (final line in invoice.lines)
          [
            line.productName,
            '${line.quantity}',
            _money.format(line.unitPriceHt),
            '${line.vatRate.percent} %',
            _money.format(line.totalHt),
          ],
      ],
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
      headerDecoration: const pw.BoxDecoration(color: _green),
      cellAlignments: {
        1: pw.Alignment.centerRight,
        2: pw.Alignment.centerRight,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
    );
  }

  pw.Widget _totals(Invoice invoice) {
    pw.Widget row(String label, String value, {bool bold = false}) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null)),
            pw.Text(value, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null)),
          ],
        );

    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.SizedBox(
        width: 220,
        child: pw.Column(
          children: [
            row('Total HT', _money.format(invoice.subtotalHt)),
            row('TVA', _money.format(invoice.totalVat)),
            pw.Divider(),
            row('Total TTC', _money.format(invoice.totalTtc), bold: true),
            if (!invoice.isFullyPaid) ...[
              row('Versé', _money.format(invoice.amountPaid)),
              row('Reste à payer', _money.format(invoice.balanceDue), bold: true),
            ],
          ],
        ),
      ),
    );
  }
}
