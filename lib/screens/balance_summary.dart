import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'rent_collection_screen.dart';

class BalanceSummaryScreen extends StatefulWidget {
  const BalanceSummaryScreen({super.key});

  @override
  State<BalanceSummaryScreen> createState() => _BalanceSummaryScreenState();
}

class _BalanceSummaryScreenState extends State<BalanceSummaryScreen> {
  final currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
  final monthId = DateFormat('yyyy_MM').format(DateTime.now());

  bool isLoading = true;
  List<_ProjectBalance> projectBalances = [];

  @override
  void initState() {
    super.initState();
    fetchProjectBalances();
  }

  Future<void> fetchProjectBalances() async {
    final firestore = FirebaseFirestore.instance;
    List<_ProjectBalance> result = [];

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
        double balance = total - paid;

        if (balance > 0) {
          result.add(_ProjectBalance(
            projectId: project.id,
            projectName: project.id.replaceAll('_', ' '),
            total: total,
            paid: paid,
            balance: balance,
          ));
        }
      }

      result.sort((a, b) => b.balance.compareTo(a.balance)); // ترتيب تنازلي

      setState(() {
        projectBalances = result;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching balances: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Balance Summary'),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : projectBalances.isEmpty
          ? const Center(child: Text('No outstanding balances.'))
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: projectBalances.length,
        itemBuilder: (context, index) {
          final pb = projectBalances[index];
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
                    const Icon(Icons.business, size: 32, color: Colors.blueGrey),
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
                              const Text("Balance: ",
                                  style: TextStyle(
                                      fontWeight: FontWeight.w500)),
                              Text(currency.format(pb.balance),
                                  style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Text("Paid: ",
                                  style: TextStyle(
                                      fontWeight: FontWeight.w500)),
                              Text(currency.format(pb.paid),
                                  style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold)),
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

class _ProjectBalance {
  final String projectId;
  final String projectName;
  final double total;
  final double paid;
  final double balance;

  _ProjectBalance({
    required this.projectId,
    required this.projectName,
    required this.total,
    required this.paid,
    required this.balance,
  });
}
