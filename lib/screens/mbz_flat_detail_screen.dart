import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/mbz_flat_model.dart';

class MbzFlatDetailScreen extends StatelessWidget {
  final MbzFlat flat;

  const MbzFlatDetailScreen({super.key, required this.flat});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
    final total = flat.amount + flat.managementFees + flat.vatAmount;

    return Scaffold(
      appBar: AppBar(
        title: Text('Flat ${flat.flatNo}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: const [
                Icon(Icons.info_outline, color: Colors.green),
                SizedBox(width: 8),
                Text('Active', style: TextStyle(color: Colors.green, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 12),
            _infoCard(currency),
            const SizedBox(height: 16),
            _breakdownCard(currency, flat, total),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(NumberFormat currency) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoRow('Flat No.', flat.flatNo),
            _infoRow('Tenant Name', flat.tenantName),
            _infoRow('Start Date', DateFormat('dd-MMM-yyyy').format(flat.startDate)),
            _infoRow('End Date', DateFormat('dd-MMM-yyyy').format(flat.endDate)),
            _infoRow('Rent', currency.format(flat.amount)),
            _infoRow('# of Payments', flat.numberOfPayments.toString()),
            _infoRow('Security Deposit', currency.format(flat.securityDeposit)),
          ],
        ),
      ),
    );
  }

  Widget _breakdownCard(NumberFormat currency, MbzFlat flat, num total) {
    return FutureBuilder<num>(
      future: _fetchPaidAmount(flat.flatNo),
      builder: (context, snap) {
        final paidSoFar = snap.data ?? 0;
        final balance = total - paidSoFar;

        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Amount Breakdown', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _infoRow('Rent', currency.format(flat.amount)),
                _infoRow('Management Fees', currency.format(flat.managementFees)),
                _infoRow('VAT', currency.format(flat.vatAmount)),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  color: Colors.green[100],
                  child: _infoRow('Total', currency.format(total)),
                ),
                _infoRow('Paid So Far', currency.format(paidSoFar)),
                _infoRow('Remaining Balance', currency.format(balance)),
                const SizedBox(height: 20),
                const Text('Payment History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _fetchPaymentHistory(flat.flatNo),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator();
                    final payments = snapshot.data!;
                    if (payments.isEmpty) return const Text('No payments yet.');

                    return Column(
                      children: [
                        Container(
                          color: Colors.grey[200],
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          child: Row(
                            children: const [
                              Expanded(
                                flex: 4,
                                child: Center(child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(child: Text('Paid', style: TextStyle(fontWeight: FontWeight.bold))),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(child: Text('Cheque No.', style: TextStyle(fontWeight: FontWeight.bold))),
                              ),
                            ],
                          ),
                        ),
                        ...payments.map((payment) => Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: const BoxDecoration(
                            border: Border(bottom: BorderSide(color: Colors.grey)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Center(child: Text(DateFormat('dd-MMM-yyyy').format(payment['date']))),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(child: Text(currency.format(payment['amount']))),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(child: Text(payment['chequeNo'].toString())),
                              ),
                            ],
                          ),
                        )),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  Future<num> _fetchPaidAmount(String flatNo) async {
    final query = await FirebaseFirestore.instance
        .collection('projects')
        .doc('MBZ_Building')
        .collection('flats')
        .doc('flat_$flatNo')
        .collection('transactions')
        .get();

    return query.docs.fold<num>(0, (sum, doc) => sum + (doc['paid'] ?? 0));
  }

  Future<List<Map<String, dynamic>>> _fetchPaymentHistory(String flatNo) async {
    final query = await FirebaseFirestore.instance
        .collection('projects')
        .doc('MBZ_Building')
        .collection('flats')
        .doc('flat_$flatNo')
        .collection('transactions')
        .orderBy('date')
        .get();

    return query.docs.map((doc) {
      final data = doc.data();
      return {
        'date': (data['date'] as Timestamp).toDate(),
        'amount': data['paid'] ?? 0,
        'chequeNo': data['chequeNo'] ?? '—',
      };
    }).toList();
  }
}
