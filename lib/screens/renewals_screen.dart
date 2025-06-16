import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RenewalsScreen extends StatefulWidget {
  const RenewalsScreen({super.key});

  @override
  State<RenewalsScreen> createState() => _RenewalsScreenState();
}

class _RenewalsScreenState extends State<RenewalsScreen> {
  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  final _dateFmt = DateFormat('d MMMM yyyy');
  final _flatsSnap =
  FirebaseFirestore.instance.collectionGroup('flats').snapshots();

  String _projectName(DocumentReference ref) =>
      ref.parent.parent!.id.replaceAll('_', ' ');

  ListTile _flatTile(QueryDocumentSnapshot doc) {
    final d = doc.data()! as Map<String, dynamic>;
    final tenant = d['tenantName'] ?? '—';
    final flatNo = d['flatNo'] ?? '—';
    final amount = d['amount'] ?? 0;
    final endDate = (d['endDate'] as Timestamp).toDate();
    final project = _projectName(doc.reference);

    return ListTile(
      dense: true,
      leading: const Icon(Icons.apartment_outlined),
      title: Text(tenant, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('Flat $flatNo • $project'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(_currency.format(amount),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(_dateFmt.format(endDate), style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final in30Days = today.add(const Duration(days: 30));
    final in60Days = today.add(const Duration(days: 60));
    final in90Days = today.add(const Duration(days: 90));

    return Scaffold(
      appBar: AppBar(title: const Text('Renewals')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsSnap,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs.where((e) => e['endDate'] != null);

          final expired = docs
              .where((d) =>
              (d['endDate'] as Timestamp).toDate().isBefore(today))
              .toList();

          final upcoming30 = docs
              .where((d) {
            final end = (d['endDate'] as Timestamp).toDate();
            return end.isAfter(today) && end.isBefore(in30Days);
          })
              .toList()
            ..sort((a, b) => (a['endDate'] as Timestamp)
                .toDate()
                .compareTo((b['endDate'] as Timestamp).toDate()));

          final upcoming60 = docs
              .where((d) {
            final end = (d['endDate'] as Timestamp).toDate();
            return end.isAfter(in30Days) && end.isBefore(in60Days);
          })
              .toList()
            ..sort((a, b) => (a['endDate'] as Timestamp)
                .toDate()
                .compareTo((b['endDate'] as Timestamp).toDate()));

          final upcoming90 = docs
              .where((d) {
            final end = (d['endDate'] as Timestamp).toDate();
            return end.isAfter(in60Days) && end.isBefore(in90Days);
          })
              .toList()
            ..sort((a, b) => (a['endDate'] as Timestamp)
                .toDate()
                .compareTo((b['endDate'] as Timestamp).toDate()));

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              // 🔴 Expired
              ExpansionTile(
                initiallyExpanded: false,
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                title: Text(
                  'Expired Contracts (${expired.length})',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.red),
                ),
                children: expired.isEmpty
                    ? [
                  const Padding(
                    padding:
                    EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    child: Text('No expired contracts',
                        style: TextStyle(color: Colors.grey)),
                  )
                ]
                    : expired.map(_flatTile).toList(),
              ),
              const SizedBox(height: 12),

              // 🟠 Next 30 Days
              ExpansionTile(
                initiallyExpanded: true,
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                title: Text(
                  'Renewals (Next 30 Days) (${upcoming30.length})',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange),
                ),
                children: upcoming30.isEmpty
                    ? [
                  const Padding(
                    padding:
                    EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    child: Text('No upcoming renewals',
                        style: TextStyle(color: Colors.grey)),
                  )
                ]
                    : upcoming30.map(_flatTile).toList(),
              ),
              const SizedBox(height: 12),

              // 🔵 Next 60 Days
              ExpansionTile(
                initiallyExpanded: false,
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                title: Text(
                  'Renewals (Next 60 Days) (${upcoming60.length})',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue),
                ),
                children: upcoming60.isEmpty
                    ? [
                  const Padding(
                    padding:
                    EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    child: Text('No upcoming renewals',
                        style: TextStyle(color: Colors.grey)),
                  )
                ]
                    : upcoming60.map(_flatTile).toList(),
              ),
              const SizedBox(height: 12),

              // 🟢 Next 90 Days
              ExpansionTile(
                initiallyExpanded: false,
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                title: Text(
                  'Renewals (Next 90 Days) (${upcoming90.length})',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green),
                ),
                children: upcoming90.isEmpty
                    ? [
                  const Padding(
                    padding:
                    EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                    child: Text('No upcoming renewals',
                        style: TextStyle(color: Colors.grey)),
                  )
                ]
                    : upcoming90.map(_flatTile).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}
