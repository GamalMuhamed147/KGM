import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class PdcChequesScreen extends StatefulWidget {
  const PdcChequesScreen({super.key});

  @override
  State<PdcChequesScreen> createState() => _PdcChequesScreenState();
}

class _PdcChequesScreenState extends State<PdcChequesScreen> {
  String? selectedProject;
  String? paymentStatus = 'unpaid'; // default: show unpaid only
  String? selectedBank;
  DateTime? fromDate;
  DateTime? toDate;
  String searchText = '';
  final TextEditingController searchController = TextEditingController();
  final formatCurrency = NumberFormat.currency(
    locale: "en_AE",
    symbol: "AED ",
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDC Cheques'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'export') {
                // جلب كل الشيكات ثم تطبيق الفلاتر نفسها
                final snapshot = await FirebaseFirestore.instance
                    .collection('PDC_Cheques')
                    .get();
                final allCheques = snapshot.docs
                    .map((doc) => doc.data())
                    .toList();

                final filteredCheques = allCheques.where((chq) {
                  final date = (chq['date'] as Timestamp).toDate();
                  final matchesProject = selectedProject == null ||
                      chq['project'] == selectedProject;
                  final matchesBank = selectedBank == null ||
                      chq['bank'] == selectedBank;
                  final matchesFromDate = fromDate == null ||
                      date.isAfter(fromDate!.subtract(const Duration(days: 1)));
                  final matchesToDate = toDate == null ||
                      date.isBefore(toDate!.add(const Duration(days: 1)));
                  final matchesSearch = searchText.isEmpty ||
                      chq['chequeNo']
                          .toString()
                          .toLowerCase()
                          .contains(searchText.toLowerCase());
                  final matchesStatus = paymentStatus == null ||
                      (paymentStatus == 'paid' && chq['paid'] == true) ||
                      (paymentStatus == 'unpaid' && chq['paid'] != true);

                  return matchesProject &&
                      matchesBank &&
                      matchesFromDate &&
                      matchesToDate &&
                      matchesSearch &&
                      matchesStatus;
                }).toList();

                final total = filteredCheques.fold<num>(
                  0,
                      (sum, chq) => sum + ((chq['amount'] ?? 0) as num),
                );

                await _exportToPDF(filteredCheques, total.toInt());
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'export', child: Text('Export PDF')),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('PDC_Cheques')
            .orderBy('date')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allCheques = snapshot.data!.docs
              .map((doc) => doc.data() as Map<String, dynamic>)
              .toList();

          final filteredCheques = allCheques.where((chq) {
            final date = (chq['date'] as Timestamp).toDate();
            final matchesProject = selectedProject == null ||
                chq['project'] == selectedProject;
            final matchesBank = selectedBank == null ||
                chq['bank'] == selectedBank;
            final matchesFromDate = fromDate == null ||
                date.isAfter(fromDate!.subtract(const Duration(days: 1)));
            final matchesToDate = toDate == null ||
                date.isBefore(toDate!.add(const Duration(days: 1)));
            final matchesSearch = searchText.isEmpty ||
                chq['chequeNo']
                    .toString()
                    .toLowerCase()
                    .contains(searchText.toLowerCase());
            final matchesStatus = paymentStatus == null ||
                (paymentStatus == 'paid' && chq['paid'] == true) ||
                (paymentStatus == 'unpaid' && chq['paid'] != true);

            return matchesProject &&
                matchesBank &&
                matchesFromDate &&
                matchesToDate &&
                matchesSearch &&
                matchesStatus;
          }).toList();

          filteredCheques.sort((a, b) => (a['date'] as Timestamp)
              .toDate()
              .compareTo((b['date'] as Timestamp).toDate()));

          final totalAmount = filteredCheques
              .where((chq) => chq['paid'] != true)
              .fold<int>(
              0, (sum, chq) => sum + ((chq['amount'] ?? 0) as num).toInt());

          return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    labelText: 'Search by Cheque No',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.numberWithOptions(decimal: false),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (value) => setState(() => searchText = value),
                ),
                const SizedBox(height: 10),
                // فلتر المشروع في سطر لوحده
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Filter by Project'),
                  value: selectedProject,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: null, child: Text("All Projects")),
                    ...{for (var chq in allCheques) chq['project']}.toSet().map((proj) {
                      return DropdownMenuItem(value: proj, child: Text(proj));
                    }),
                  ],
                  onChanged: (value) => setState(() => selectedProject = value),
                ),
                const SizedBox(height: 10),
                // سطر جديد يحتوي على فلتر البنك والحالة
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Filter by Bank'),
                        value: selectedBank,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(value: null, child: Text("All Banks")),
                          ...{for (var chq in allCheques) chq['bank']}.toSet().map((bank) {
                            return DropdownMenuItem(value: bank, child: Text(bank));
                          }),
                        ],
                        onChanged: (value) => setState(() => selectedBank = value),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Filter by Status'),
                        value: paymentStatus,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'unpaid', child: Text("Unpaid")),
                          DropdownMenuItem(value: 'paid', child: Text("Paid")),
                          DropdownMenuItem(value: null, child: Text("All")),
                        ],
                        onChanged: (value) => setState(() => paymentStatus = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(fromDate == null ? 'From Date' : DateFormat.yMMMd().format(fromDate!)),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: fromDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => fromDate = picked);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(toDate == null ? 'To Date' : DateFormat.yMMMd().format(toDate!)),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: toDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => toDate = picked);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          fromDate = null;
                          toDate = null;
                          selectedProject = null;
                          selectedBank = null;
                          searchText = '';
                          searchController.clear();
                        });
                      },
                      tooltip: 'Reset All Filters',
                      icon: const Icon(Icons.refresh, color: Colors.redAccent),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: filteredCheques.length,
                    separatorBuilder: (_, __) => const Divider(thickness: 1.5),
                    itemBuilder: (context, index) {
                      final chq = filteredCheques[index];
                      final isPaid = chq['paid'] == true;
                      final date = (chq['date'] as Timestamp).toDate();
                      final isOverdue = date.isBefore(DateTime.now());
                      final isDueSoon = !isOverdue && date.isBefore(DateTime.now().add(const Duration(days: 7)));

                      return GestureDetector(
                        onLongPress: () {
                          final details = '''
🏢 Project: ${chq['project']}
📅 Date: ${DateFormat.yMMMd().format(date)}
🔢 Cheque No: ${chq['chequeNo']}
📝 Description: ${chq['description']}
💰 Amount: ${formatCurrency.format(chq['amount'])}
🏦 Bank: ${chq['bank']}
''';
                          Clipboard.setData(ClipboardData(text: details));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Cheque details copied')),
                          );
                        },
                        child: Card(
                          elevation: 3,
                          color: isPaid
                              ? Colors.green[50]
                              : isOverdue
                              ? Colors.red[50]
                              : null,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('🏢 Project: ${chq['project']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                Text('📅 Date: ${DateFormat.yMMMd().format(date)}', style: const TextStyle(fontSize: 16)),
                                Text('🔢 Cheque No: ${chq['chequeNo']}', style: const TextStyle(fontSize: 16)),
                                Text('📝 Description: ${chq['description']}', style: const TextStyle(fontSize: 16)),
                                Text('💰 Amount: ${formatCurrency.format(chq['amount'])}', style: const TextStyle(fontSize: 16)),
                                Text('🏦 Bank: ${chq['bank']}', style: const TextStyle(fontSize: 16)),
                                if (isOverdue)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8.0),
                                    child: Text('🔴 Overdue Cheque', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                                  ),
                                if (isDueSoon)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8.0),
                                    child: Text('⚠️ Due Soon', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange)),
                                  ),
                                if (isPaid)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8.0),
                                    child: Text('✅ Paid Cheque', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.yellow[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '💳 Total PDC Cheques: ${formatCurrency.format(totalAmount)}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportToPDF(List<Map<String, dynamic>> cheques, int totalAmount) async {
    final pdf = pw.Document();
    final monthYear = DateFormat.yMMMM().format(DateTime.now());

    // إعداد بيانات الجدول
    final tableData = cheques.asMap().entries.map((entry) {
      final i = entry.key;
      final chq = entry.value;
      final date = (chq['date'] as Timestamp).toDate();
      return [
        '${i + 1}',
        chq['project'] ?? '',
        DateFormat.yMMMd().format(date),
        chq['chequeNo'].toString(),
        chq['description'] ?? '',
        formatCurrency.format(chq['amount'] ?? 0),
        chq['bank'] ?? '',
      ];
    }).toList();

    // صف الإجمالي في الأسفل
    tableData.add([
      '',
      '',
      '',
      '',
      'Total PDC Cheques for Month of $monthYear',
      formatCurrency.format(totalAmount),
      '',
    ]);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape, // landscape orientation
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Text(
            'PDC Cheques for $monthYear',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 16),
          pw.Table.fromTextArray(
            headers: const [
              'S.N',
              'Project',
              'Date',
              'Cheque No.',
              'Description',
              'Amount',
              'Bank',
            ],
            data: tableData,
            headerStyle: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold), // removed const
            headerDecoration: pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignments: { 5: pw.Alignment.centerRight },
            columnWidths: {
              0: pw.FlexColumnWidth(1),
              1: pw.FlexColumnWidth(3),
              2: pw.FlexColumnWidth(2),
              3: pw.FlexColumnWidth(2),
              4: pw.FlexColumnWidth(4),
              5: pw.FlexColumnWidth(2),
              6: pw.FlexColumnWidth(2),
            },
            cellHeight: 25,
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      format: PdfPageFormat.a4.landscape,
    );
  }
}
