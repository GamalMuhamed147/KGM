// lib/screens/receipt_cheques/services/pdf/receipt_export_service.dart
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../models/receipt_cheque.dart';

class ReceiptExportService {
  final _fmt = NumberFormat.currency(locale: "en_AE", symbol: "AED ", decimalDigits: 2);

  Future<void> export(List<ReceiptCheque> cheques) async {
    if (cheques.isEmpty) return;

    final logoBytes = (await rootBundle.load('pdf_assets/logo.png')).buffer.asUint8List();
    final pdf = pw.Document();
    cheques.sort((a, b) => a.date.compareTo(b.date));

    final monthYear = DateFormat.yMMMM().format(cheques.first.date);
    final fileName = 'Receipt_Cheques_${monthYear.replaceAll(" ", "_")}.pdf';
    final total = cheques.fold<num>(0, (s, c) => s + c.amount);

    final headers = ['#', 'Project', 'Date', 'Cheque', 'Desc', 'Amount', 'Bank', 'Status'];
    final rows = cheques.asMap().entries.map((e) {
      final i = e.key + 1;
      final c = e.value;
      return [
        '$i',
        c.project,
        DateFormat.yMMMd().format(c.date),
        c.chequeNo,
        (c.description ?? '').trim(),
        _fmt.format(c.amount),
        c.bank,
        c.isPaid ? 'Paid' : 'Unpaid',
      ];
    }).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Receipt Cheques – $monthYear',
                  style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
              pw.Image(pw.MemoryImage(logoBytes), width: 90),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Table(
            border: pw.TableBorder.all(width: .5, color: PdfColors.grey600),
            columnWidths: const {
              0: pw.FlexColumnWidth(1),
              1: pw.FlexColumnWidth(2.5),
              2: pw.FlexColumnWidth(2),
              3: pw.FlexColumnWidth(2),
              4: pw.FlexColumnWidth(4),
              5: pw.FlexColumnWidth(2),
              6: pw.FlexColumnWidth(2),
              7: pw.FlexColumnWidth(1.5),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: headers
                    .map((h) => pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Center(child: pw.Text(h, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                ))
                    .toList(),
              ),
              ...rows.map(
                    (r) => pw.TableRow(
                  children: r
                      .map((cell) => pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Center(child: pw.Text(cell.toString(), maxLines: 1, softWrap: false)),
                  ))
                      .toList(),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text('Total: ${_fmt.format(total)}',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    if (kIsWeb) {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } else {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/$fileName';
      final file = File(path)..writeAsBytesSync(bytes);
      await Share.shareXFiles([XFile(path)], text: 'Receipt Cheques – $monthYear');
    }
  }
}
