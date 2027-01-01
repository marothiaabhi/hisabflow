import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/models.dart';
import '../state/app_store.dart';
import '../widgets/common_widgets.dart';

class PdfService {
  static String _money(double val, String currency) {
    final sym = currency == 'INR'
        ? 'Rs.'
        : (currencySymbols[currency] ?? currency);
    final nf = NumberFormat('#,##0.00', currency == 'INR' ? 'en_IN' : 'en_US');
    return '$sym ${nf.format(val)}';
  }

  static Future<Uint8List> buildInvoicePdf({
    required BusinessProfile profile,
    required Invoice invoice,
    required double paidAmount,
    required InvoiceThemeStyle style,
    Party? party,
  }) async {
    final doc = pw.Document();
    final interState = invoice.isInterState(profile.state);
    final balance = (invoice.netPayable - paidAmount).clamp(0.0, double.infinity);

    final PdfColor accent = switch (style) {
      InvoiceThemeStyle.classicIndigo => PdfColor.fromInt(0xFF1D4ED8),
      InvoiceThemeStyle.modernExecutive => PdfColor.fromInt(0xFF0F766E),
      InvoiceThemeStyle.minimalGst => PdfColor.fromInt(0xFF1E293B),
      InvoiceThemeStyle.thermal80 => PdfColors.black,
    };

    if (style == InvoiceThemeStyle.thermal80) {
      doc.addPage(
        pw.Page(
          pageFormat: const PdfPageFormat(
            80 * PdfPageFormat.mm,
            220 * PdfPageFormat.mm,
            marginAll: 4 * PdfPageFormat.mm,
          ),
          build: (ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                profile.name,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 2),
              pw.Text('GSTIN: ${profile.gstin}', style: const pw.TextStyle(fontSize: 7)),
              pw.Text(profile.phone, style: const pw.TextStyle(fontSize: 7)),
              pw.Divider(thickness: 0.5),
              pw.Text(
                '${invoice.docType.label(false).toUpperCase()} - ${invoice.number}',
                style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Date: ${Fmt.date(invoice.issueDate)}',
                style: const pw.TextStyle(fontSize: 7),
              ),
              pw.Divider(thickness: 0.5),
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Text(
                  'To: ${invoice.partyName}',
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(height: 4),
              ...invoice.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          '${item.name}\n${item.qty} x ${item.rate.toStringAsFixed(0)} (${item.hsnSac})',
                          style: const pw.TextStyle(fontSize: 7),
                        ),
                      ),
                      pw.Text(
                        _money(item.lineTotal, invoice.currency),
                        style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              pw.Divider(thickness: 0.5),
              _thermalRow('Taxable', _money(invoice.taxableValue, invoice.currency)),
              if (invoice.taxTotal > 0)
                _thermalRow('GST', _money(invoice.taxTotal, invoice.currency)),
              if (invoice.tdsAmount > 0)
                _thermalRow('TDS (${invoice.tdsSection.rate}%)', '-${_money(invoice.tdsAmount, invoice.currency)}'),
              pw.Divider(thickness: 0.8),
              _thermalRow('TOTAL', _money(invoice.netPayable, invoice.currency), bold: true),
              _thermalRow('Paid', _money(paidAmount, invoice.currency)),
              _thermalRow('Balance', _money(balance, invoice.currency), bold: true),
              if (profile.upiId.isNotEmpty) ...[
                pw.SizedBox(height: 8),
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: Fmt.upiUri(
                    upiId: profile.upiId,
                    name: profile.name,
                    amount: balance > 0 ? balance : invoice.netPayable,
                    note: invoice.number,
                  ),
                  width: 65,
                  height: 65,
                ),
                pw.SizedBox(height: 2),
                pw.Text('UPI: ${profile.upiId}', style: const pw.TextStyle(fontSize: 7)),
              ],
              pw.SizedBox(height: 8),
              pw.Text('Thank you! Powered by HisabFlow', style: const pw.TextStyle(fontSize: 6.5)),
            ],
          ),
        ),
      );
      return doc.save();
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: style == InvoiceThemeStyle.minimalGst
                  ? PdfColors.white
                  : accent,
              borderRadius: pw.BorderRadius.circular(6),
              border: style == InvoiceThemeStyle.minimalGst
                  ? pw.Border.all(color: PdfColors.grey400)
                  : null,
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        profile.name,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: style == InvoiceThemeStyle.minimalGst
                              ? PdfColors.black
                              : PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        profile.address,
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          color: style == InvoiceThemeStyle.minimalGst
                              ? PdfColors.grey700
                              : PdfColors.grey200,
                        ),
                      ),
                      pw.Text(
                        'GSTIN: ${profile.gstin} | PAN: ${profile.pan}',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          color: style == InvoiceThemeStyle.minimalGst
                              ? PdfColors.grey800
                              : PdfColors.white,
                        ),
                      ),
                      if (invoice.isExportLut && profile.lutNumber.isNotEmpty)
                        pw.Text(
                          'LUT No.: ${profile.lutNumber}',
                          style: pw.TextStyle(
                            fontSize: 8,
                            color: style == InvoiceThemeStyle.minimalGst
                                ? PdfColors.grey800
                                : PdfColors.grey200,
                          ),
                        ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      invoice.docType.label(false).toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                        color: style == InvoiceThemeStyle.minimalGst
                            ? accent
                            : PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '# ${invoice.number}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: style == InvoiceThemeStyle.minimalGst
                            ? PdfColors.black
                            : PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Date: ${Fmt.date(invoice.issueDate)}',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: style == InvoiceThemeStyle.minimalGst
                            ? PdfColors.grey700
                            : PdfColors.grey200,
                      ),
                    ),
                    pw.Text(
                      'Due: ${Fmt.date(invoice.dueDate)}',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: style == InvoiceThemeStyle.minimalGst
                            ? PdfColors.grey700
                            : PdfColors.grey200,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Bill To & Meta
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BILL TO',
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        invoice.partyName,
                        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                      ),
                      if (party != null && party.address.isNotEmpty)
                        pw.Text(party.address, style: const pw.TextStyle(fontSize: 8.5)),
                      if (invoice.partyGstin.isNotEmpty)
                        pw.Text('GSTIN: ${invoice.partyGstin}', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Text(
                        'Place of Supply: ${invoice.placeOfSupply}',
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                flex: 2,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'PROJECT / REF',
                        style: pw.TextStyle(
                          fontSize: 7.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        invoice.projectName.isEmpty ? '-' : invoice.projectName,
                        style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                      ),
                      if (invoice.poNumber.isNotEmpty)
                        pw.Text('PO No.: ${invoice.poNumber}', style: const pw.TextStyle(fontSize: 8.5)),
                      pw.Text(
                        'Tax Type: ${invoice.isExportLut ? 'Export (0% LUT)' : (interState ? 'IGST (Inter-state)' : 'CGST + SGST')}',
                        style: const pw.TextStyle(fontSize: 8.5),
                      ),
                      if (invoice.currency != 'INR')
                        pw.Text(
                          'FX Rate: 1 ${invoice.currency} = Rs.${invoice.exchangeRate}',
                          style: const pw.TextStyle(fontSize: 8),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          // Items Table
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 8.5,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: accent),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            columnWidths: {
              0: const pw.FlexColumnWidth(3.2),
              1: const pw.FlexColumnWidth(1.0),
              2: const pw.FlexColumnWidth(0.9),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(0.8),
              5: const pw.FlexColumnWidth(1.4),
            },
            headers: ['Service / Item', 'SAC/HSN', 'Qty', 'Rate', 'GST%', 'Total'],
            data: invoice.items
                .map(
                  (e) => [
                    e.description.isEmpty ? e.name : '${e.name}\n${e.description}',
                    e.hsnSac,
                    '${e.qty} ${e.unit}',
                    _money(e.rate, invoice.currency),
                    invoice.isExportLut ? '0%' : '${e.gstRate.toStringAsFixed(0)}%',
                    _money(e.lineTotal, invoice.currency),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 16),

          // Bottom Section: Bank + QR + Totals
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BANK & UPI DETAILS',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text('${profile.bankName} (${profile.bankBranch})', style: const pw.TextStyle(fontSize: 8.5)),
                    pw.Text('A/C: ${profile.accountNumber} | IFSC: ${profile.ifscCode}', style: const pw.TextStyle(fontSize: 8.5)),
                    pw.Text('UPI ID: ${profile.upiId}', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
                    if (profile.upiId.isNotEmpty && invoice.currency == 'INR') ...[
                      pw.SizedBox(height: 8),
                      pw.Row(
                        children: [
                          pw.BarcodeWidget(
                            barcode: pw.Barcode.qrCode(),
                            data: Fmt.upiUri(
                              upiId: profile.upiId,
                              name: profile.name,
                              amount: balance > 0 ? balance : invoice.netPayable,
                              note: invoice.number,
                            ),
                            width: 68,
                            height: 68,
                          ),
                          pw.SizedBox(width: 8),
                          pw.Text(
                            'Scan with any UPI app\n(GPay / PhonePe / Paytm)',
                            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                flex: 2,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey50,
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    children: [
                      _summaryRow('Taxable Value', _money(invoice.taxableValue, invoice.currency)),
                      if (invoice.totalDiscount > 0)
                        _summaryRow('Discount', '- ${_money(invoice.totalDiscount, invoice.currency)}'),
                      if (invoice.taxTotal > 0 && interState)
                        _summaryRow('IGST', _money(invoice.taxTotal, invoice.currency)),
                      if (invoice.taxTotal > 0 && !interState) ...[
                        _summaryRow('CGST', _money(invoice.taxTotal / 2, invoice.currency)),
                        _summaryRow('SGST', _money(invoice.taxTotal / 2, invoice.currency)),
                      ],
                      if (invoice.tdsAmount > 0)
                        _summaryRow(
                          'TDS (${invoice.tdsSection.rate}%)',
                          '- ${_money(invoice.tdsAmount, invoice.currency)}',
                        ),
                      if (invoice.roundOffDiff.abs() > 0.001)
                        _summaryRow('Round Off', _money(invoice.roundOffDiff, invoice.currency)),
                      pw.Divider(color: PdfColors.grey400),
                      _summaryRow(
                        'Net Payable',
                        _money(invoice.netPayable, invoice.currency),
                        bold: true,
                        color: accent,
                      ),
                      if (paidAmount > 0) ...[
                        _summaryRow('Received', _money(paidAmount, invoice.currency)),
                        _summaryRow('Balance Due', _money(balance, invoice.currency), bold: true),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // Terms & Signatory
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'TERMS & CONDITIONS',
                      style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey600),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      invoice.terms.isEmpty ? profile.defaultTerms : invoice.terms,
                      style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 24),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Container(width: 120, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    profile.signatoryName,
                    style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text('Authorized Signatory', style: const pw.TextStyle(fontSize: 7)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Text(
              'Amount in Words: ${GstHelper.amountInWords(invoice.netPayable, currency: invoice.currency)}',
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Center(
            child: pw.Text(
              'Generated offline with HisabFlow v3.0.0',
              style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _summaryRow(String k, String v, {bool bold = false, PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            k,
            style: pw.TextStyle(
              fontSize: bold ? 9.5 : 8.2,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color ?? PdfColors.grey800,
            ),
          ),
          pw.Text(
            v,
            style: pw.TextStyle(
              fontSize: bold ? 9.5 : 8.2,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color ?? PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _thermalRow(String k, String v, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(k, style: pw.TextStyle(fontSize: bold ? 8 : 7, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
          pw.Text(v, style: pw.TextStyle(fontSize: bold ? 8 : 7, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }
}
