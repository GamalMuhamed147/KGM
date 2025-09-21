import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:number_to_words_english/number_to_words_english.dart';
import 'package:flutter/services.dart' show rootBundle;

class ReceiptVoucherScreen extends StatefulWidget {
  const ReceiptVoucherScreen({super.key});

  @override
  State<ReceiptVoucherScreen> createState() => _ReceiptVoucherScreenState();
}

class _ReceiptVoucherScreenState extends State<ReceiptVoucherScreen> {
  final nameController = TextEditingController();
  final amountController = TextEditingController();
  final roomNoController = TextEditingController();

  String? selectedMonth;
  String? selectedPaymentMethod = 'Cash';
  String amountInWords = '';

  final List<String> months = List.generate(12, (index) {
    final now = DateTime.now();
    final monthDate = DateTime(now.year, now.month + index, 1);
    return DateFormat('MMMM yyyy').format(monthDate);
  });

  final List<String> paymentMethods = ['Cash', 'Transfer'];

  late pw.Font arabicFont;

  @override
  void initState() {
    super.initState();

    amountController.addListener(() {
      final text = amountController.text.replaceAll(',', '');
      final number = int.tryParse(text);
      if (number != null) {
        final raw = NumberToWordsEnglish.convert(number);
        setState(() {
          amountInWords = _toTitleCase(raw) + " only.";
        });
      } else {
        setState(() {
          amountInWords = '';
        });
      }
    });

    final now = DateTime.now();
    selectedMonth = DateFormat('MMMM yyyy').format(now);
  }

  String _toTitleCase(String input) {
    return input
        .split(' ')
        .map((word) => word.isNotEmpty
        ? word[0].toUpperCase() + word.substring(1).toLowerCase()
        : '')
        .join(' ');
  }

  pw.Widget _buildCompanyHeader(pw.ImageProvider logoImage) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Image(logoImage, width: 60),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text('شركة كولكاتا للصيانة العامة وإدارة العقارات', style: pw.TextStyle(font: arabicFont, fontSize: 14)),
                  pw.SizedBox(height: 2),
                  pw.Text('Kolkata General Maintenance and Properties Management', style: pw.TextStyle(fontSize: 14)),
                  pw.SizedBox(height: 2),
                  pw.Text('📞 +971 509324680 / +971 559013143', style: pw.TextStyle(fontSize: 12)),
                  pw.Text('✉️ kgmandpm@gmail.com', style: pw.TextStyle(fontSize: 12)),
                  pw.Text('📬 P.O. Box: 43009 Abu Dhabi - UAE', style: pw.TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        pw.Divider(thickness: 1),
      ],
    );
  }

  Future<void> _generatePdf() async {
    arabicFont = pw.Font.ttf(await rootBundle.load('lib/assets/fonts/Cairo-Regular.ttf'));

    final pdf = pw.Document();
    final formatter = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
    final now = DateFormat('dd MMMM yyyy').format(DateTime.now());
    final double amountValue = double.tryParse(amountController.text.replaceAll(',', '')) ?? 0;
    final description = "Rent Payment for Room No. ${roomNoController.text} for Month of $selectedMonth";

    final logoBytes = await rootBundle.load('lib/assets/logo.png');
    final stampBytes = await rootBundle.load('lib/assets/stamp.png');

    final logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    final stampImage = pw.MemoryImage(stampBytes.buffer.asUint8List());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(32),
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(width: 1),
              ),
              padding: const pw.EdgeInsets.all(20),
              child: pw.Stack(
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      _buildCompanyHeader(logoImage),

                      pw.Center(
                        child: pw.Text(
                          "RECEIPT VOUCHER",
                          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.SizedBox(height: 30),

                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text("Date: $now", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                          pw.Container(
                            padding: const pw.EdgeInsets.all(8),
                            decoration: pw.BoxDecoration(
                              border: pw.Border.all(width: 1),
                            ),
                            child: pw.Text("Amount: ${formatter.format(amountValue)}", style: pw.TextStyle(fontSize: 14)),
                          ),
                        ],
                      ),

                      pw.SizedBox(height: 20),
                      pw.Text("Received From: ${nameController.text}", style: pw.TextStyle(fontSize: 14)),
                      pw.SizedBox(height: 16),
                      pw.Text("Room No.: ${roomNoController.text}", style: pw.TextStyle(fontSize: 14)),
                      pw.SizedBox(height: 16),

                      pw.Text("Payment Method: $selectedPaymentMethod", style: pw.TextStyle(fontSize: 14)),
                      pw.SizedBox(height: 20),

                      pw.Text("Amount in Words: $amountInWords", style: pw.TextStyle(fontSize: 14)),
                      pw.SizedBox(height: 20),
                      pw.Text("Description: $description", style: pw.TextStyle(fontSize: 14)),
                      pw.Spacer(),
                      pw.SizedBox(height: 16),

                      pw.Center(
                        child: pw.Text(
                          "This receipt is system-generated and does not require signature",
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontStyle: pw.FontStyle.italic,
                            color: PdfColors.red,
                          ),
                        ),
                      ),
                    ],
                  ),

                  pw.Positioned(
                    bottom: 10,
                    left: 10,
                    child: pw.Image(stampImage, width: 80, height: 80),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final filename = "${roomNoController.text.trim()} Receipt.pdf";
    final file = File("${output.path}/$filename");
    await file.writeAsBytes(await pdf.save());

    await Printing.sharePdf(bytes: await pdf.save(), filename: filename);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Receipt Voucher")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: "Tenant Name")),
            TextField(
              controller: roomNoController,
              decoration: const InputDecoration(labelText: "Room No."),
              keyboardType: TextInputType.text,
            ),
            TextField(
              controller: amountController,
              decoration: const InputDecoration(labelText: "Amount"),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            if (amountInWords.isNotEmpty)
              Text(
                amountInWords,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: "Month"),
              value: selectedMonth,
              items: months.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
              onChanged: (val) => setState(() => selectedMonth = val),
            ),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: "Payment Method"),
              value: selectedPaymentMethod,
              items: paymentMethods.map((method) => DropdownMenuItem(value: method, child: Text(method))).toList(),
              onChanged: (val) => setState(() => selectedPaymentMethod = val),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _generatePdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text("Generate PDF & Share"),
            )
          ],
        ),
      ),
    );
  }
}
