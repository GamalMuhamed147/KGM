import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';



class BankLoanScreen extends StatefulWidget {
  const BankLoanScreen({super.key});

  @override
  State<BankLoanScreen> createState() => _BankLoanScreenState();
}

class _BankLoanScreenState extends State<BankLoanScreen> {
  bool showInstallments = false;

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      return DateFormat.yMMMMd().format(value.toDate());
    }
    return "Not set";
  }

  String formatNumber(num value) {
    return NumberFormat("#,##0.00").format(value);
  }

  Widget buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              "$label:",
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loanRef = FirebaseFirestore.instance.collection('Bank_Loan').doc('kolkata_general');
    final installmentsRef = loanRef.collection('installments');

    return Scaffold(
      appBar: AppBar(title: const Text("Bank Loan")),
      body: FutureBuilder<DocumentSnapshot>(
        future: loanRef.get(),
        builder: (context, loanSnapshot) {
          if (!loanSnapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docSnap = loanSnapshot.data;
          if (docSnap == null || !docSnap.exists) {
            return const Center(child: Text("Loan data not found"));
          }

          final loanData = docSnap.data() as Map<String, dynamic>;

          final disbursed = (loanData['disbursedAmount'] ?? 1) * 1.0;
          final initialFees = (loanData['initialFees'] ?? 0) * 1.0;

          const double regularInstallment = 78653;
          const double finalInstallment = 85576.97;
          final totalPayable = (regularInstallment * 23) + finalInstallment + initialFees;

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          buildRow("Type", loanData['productName'] ?? 'N/A'),
                          buildRow("Agreement #", loanData['financeNumber'] ?? 'N/A'),
                          buildRow("Disbursed Amount", "AED ${formatNumber(disbursed)}"),
                          buildRow("Installment Amount", "AED ${formatNumber(loanData['installmentAmount'] ?? 0)}"),
                          buildRow("Profit Rate", "${loanData['profitRate'] ?? 'N/A'}%"),
                          buildRow("Tenor", "${loanData['tenorMonths'] ?? 'N/A'} Months"),
                          buildRow("Maturity Date", formatDate(loanData['maturityDate'])),
                          buildRow("Payment Frequency", loanData['paymentFrequency'] ?? 'N/A'),
                          buildRow("Initial Fees", "AED ${formatNumber(initialFees)}"),
                          buildRow("Total Payable", "AED ${formatNumber(totalPayable)}"),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: installmentsRef.orderBy('date').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                      final docs = snapshot.data!.docs;

                      final paidInstallments = docs
                          .where((doc) => (doc.data() as Map<String, dynamic>)['paid'] == true)
                          .map((doc) => (doc.data() as Map<String, dynamic>)['installment'] ?? 0)
                          .fold<double>(0, (sum, item) => sum + (item as num).toDouble());

                      final totalPaid = initialFees + paidInstallments;
                      final remaining = totalPayable - totalPaid;
                      final progress = totalPaid / totalPayable;
                      final paidCount = docs.where((doc) => (doc.data() as Map<String, dynamic>)['paid'] == true).length;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Loan Repayment Progress", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0).toDouble(),
                            minHeight: 10,
                            backgroundColor: Colors.grey[300],
                            color: Colors.green,
                          ),
                          const SizedBox(height: 4),
                          Text("Paid: AED ${formatNumber(totalPaid)} / AED ${formatNumber(totalPayable)}"),
                          Text("Remaining: AED ${formatNumber(remaining)}"),
                          const SizedBox(height: 20),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                showInstallments = !showInstallments;
                              });
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Installment History ($paidCount / 24 Paid)",
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                Icon(showInstallments ? Icons.expand_less : Icons.expand_more),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (showInstallments)
                            Expanded(
                              child: ListView.separated(
                                itemCount: docs.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final inst = docs[index].data() as Map<String, dynamic>;
                                  final date = formatDate(inst['date']);
                                  final paid = inst['paid'] == true;

                                  return Card(
                                    elevation: 2,
                                    margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                    color: paid ? Colors.green[50] : Colors.red[50],
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(date, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                                const SizedBox(height: 6),
                                                Text("Amount: AED ${formatNumber(inst['installment'])}"),
                                                Text("Principal: AED ${formatNumber(inst['principal'])}"),
                                                Text("Profit: AED ${formatNumber(inst['profit'])}"),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            paid ? Icons.check_circle : Icons.error_outline,
                                            color: paid ? Colors.green : Colors.red,
                                            size: 24,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
