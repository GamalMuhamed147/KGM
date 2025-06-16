import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class MonthlyIncomeScreen extends StatefulWidget {
  const MonthlyIncomeScreen({super.key});

  @override
  State<MonthlyIncomeScreen> createState() => _MonthlyIncomeScreenState();
}

class _MonthlyIncomeScreenState extends State<MonthlyIncomeScreen> {
  final currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  String selectedProject = 'All Projects';
  String selectedMonth = '2025-06';

  bool showUnpaid = false;
  List<Map<String, dynamic>> unpaidList = [];

  late Future<QuerySnapshot> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadData();
  }

  Future<QuerySnapshot> _loadData() {
    return FirebaseFirestore.instance.collection('monthly_reports').get();
  }

  String formatMonth(String input) {
    try {
      final parts = input.split('-');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      return DateFormat('MMMM yyyy').format(DateTime(year, month));
    } catch (_) {
      return input;
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _future = _loadData();
    });
  }

  void _resetFilters() {
    final now = DateTime.now();
    setState(() {
      selectedProject = 'All Projects';
      selectedMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      showUnpaid = false;
      _future = _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: const Text('Monthly Income Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetFilters,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: FutureBuilder<QuerySnapshot>(
          future: _future,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

            final docs = snapshot.data!.docs;
            final projectSet = <String>{};
            final monthSet = <String>{};
            num totalExpected = 0;
            num totalCollected = 0;
            final flatSet = <String>{};
            unpaidList.clear();

            for (final doc in docs) {
              monthSet.add(doc.id);
            }

            for (final doc in docs) {
              final docMonthId = doc.id;
              if (selectedMonth != docMonthId) continue;

              final docData = doc.data() as Map<String, dynamic>;

              for (final entry in docData.entries) {
                final project = entry.key;
                final values = entry.value as Map<String, dynamic>;
                projectSet.add(project);

                if (selectedProject != 'All Projects' && selectedProject != project) continue;

                final flats = values['flats'] as Map<String, dynamic>? ?? {};
                for (final flatEntry in flats.entries) {
                  final flatNumber = flatEntry.key;
                  final flat = flatEntry.value as Map<String, dynamic>;
                  final amount = flat['amount'] ?? 0;
                  final isPaid = flat['isPaid'] == true;
                  final name = flat['tenant'] ?? '';

                  totalExpected += amount;
                  if (isPaid) {
                    totalCollected += amount;
                  } else {
                    unpaidList.add({
                      'flat': flatNumber,
                      'tenant': name,
                      'amount': amount,
                    });
                  }

                  flatSet.add('$project-$flatNumber');
                }
              }
            }

            final balance = totalExpected - totalCollected;
            final allProjects = ['All Projects', ...projectSet.toList()..sort()];
            final allMonths = [...monthSet.toList()..sort()];
            final monthLabel = '(${formatMonth(selectedMonth)})';

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedProject,
                        decoration: const InputDecoration(labelText: 'Project'),
                        items: allProjects.map((proj) {
                          return DropdownMenuItem(value: proj, child: Text(proj));
                        }).toList(),
                        onChanged: (val) => setState(() => selectedProject = val!),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedMonth,
                        decoration: const InputDecoration(labelText: 'Month'),
                        items: allMonths.map((m) {
                          return DropdownMenuItem(
                            value: m,
                            child: Text(formatMonth(m)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            selectedMonth = val!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                _summaryCard(
                  'Total Expected $monthLabel\n${flatSet.length} Flats',
                  totalExpected,
                  const Color(0xFFF0F0F0),
                  const Color(0xFF444444),
                ),
                const SizedBox(height: 8),
                _summaryCard(
                  'Collected $monthLabel',
                  totalCollected,
                  const Color(0xFFE0F5E9),
                  const Color(0xFF2E7D32),
                  rate: totalExpected > 0 ? (totalCollected / totalExpected * 100) : null,
                ),
                const SizedBox(height: 8),

                GestureDetector(
                  onTap: () => setState(() => showUnpaid = !showUnpaid),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text('Balance $monthLabel',
                                  style: const TextStyle(
                                      color: Color(0xFFD32F2F),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                            ),
                            Text(currency.format(balance),
                                style: const TextStyle(
                                    color: Color(0xFFD32F2F),
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            '${(totalExpected > 0 ? (balance / totalExpected * 100) : 0).toStringAsFixed(1)}%',
                            style: const TextStyle(
                                color: Color(0xFFD32F2F),
                                fontSize: 12,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (showUnpaid) const SizedBox(height: 12),
                        if (showUnpaid)
                          ...unpaidList.map((u) => Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6.0),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 13,
                                      backgroundColor: const Color(0xFFD32F2F),
                                      child: Text(
                                        u['flat'].toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        u['tenant'] ?? '',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      currency.format(u['amount']),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Divider(
                                color: Colors.grey.shade300,
                                thickness: 0.6,
                                height: 10,
                              ),
                            ],
                          )),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _summaryCard(String label, num value, Color? bg, Color? fg, {double? rate}) {
    return Card(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              Text(currency.format(value),
                  style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.bold)),
            ]),
            if (rate != null)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text('${rate.toStringAsFixed(1)}%',
                    style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w500)),
              )
          ],
        ),
      ),
    );
  }
}
