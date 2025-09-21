import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'rent_collection_screen.dart';

class PaidSummaryScreen extends StatefulWidget {
  const PaidSummaryScreen({super.key});

  @override
  State<PaidSummaryScreen> createState() => _PaidSummaryScreenState();
}

class _PaidSummaryScreenState extends State<PaidSummaryScreen> {
  final currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
  final monthId = DateFormat('yyyy_MM').format(DateTime.now());

  bool isLoading = true;
  List<_ProjectPaid> projectPaids = [];

  @override
  void initState() {
    super.initState();
    fetchProjectPaids();
  }

  Future<void> fetchProjectPaids() async {
    final firestore = FirebaseFirestore.instance;
    List<_ProjectPaid> result = [];

    try {
      final projectSnap = await firestore.collection('Rent_Collection').get();

      for (var project in projectSnap.docs) {
        double amount = 0, carry = 0, paid = 0;

        final rentSnap = await firestore
            .collection('Rent_Collection')
            .doc(project.id)
            .collection(monthId)
            .get();

        for (var doc in rentSnap.docs) {
          amount += (doc['amount'] ?? 0).toDouble();
          carry += (doc['carryForward'] ?? 0).toDouble();
          paid += (doc['amountPaid'] ?? 0).toDouble();
        }

        double total = amount + carry;

        if (paid > 0) {
          result.add(_ProjectPaid(
            projectId: project.id,
            projectName: project.id.replaceAll('_', ' '),
            total: total,
            paid: paid,
          ));
        }
      }

      result.sort((a, b) => b.paid.compareTo(a.paid)); // ترتيب تنازلي

      setState(() {
        projectPaids = result;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching paid summary: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paid Summary')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : projectPaids.isEmpty
          ? const Center(child: Text('No payments made.'))
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: projectPaids.length,
        itemBuilder: (context, index) {
          final pb = projectPaids[index];
          return Card(
            elevation: 4,
            margin: const EdgeInsets.symmetric(vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RentCollectionScreen(
                      projectId: pb.projectId,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle, size: 32, color: Colors.green),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pb.projectName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Text("Paid: ",
                                  style: TextStyle(fontWeight: FontWeight.w500)),
                              Text(currency.format(pb.paid),
                                  style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Text("Total: ",
                                  style: TextStyle(fontWeight: FontWeight.w500)),
                              Text(currency.format(pb.total),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 28),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProjectPaid {
  final String projectId;
  final String projectName;
  final double total;
  final double paid;

  _ProjectPaid({
    required this.projectId,
    required this.projectName,
    required this.total,
    required this.paid,
  });
}
