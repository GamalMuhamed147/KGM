import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/flat.dart';

class HamdanOfficesScreen extends StatefulWidget {
  const HamdanOfficesScreen({super.key});

  @override
  State<HamdanOfficesScreen> createState() => _HamdanOfficesScreenState();
}

class _HamdanOfficesScreenState extends State<HamdanOfficesScreen>
    with TickerProviderStateMixin {
  final _officesRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Hamdan_Offices')
      .collection('flats');

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(title: const Text('Hamdan Offices • Project')),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _officesRef.orderBy('flatNo').snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final flats     = snap.data!.docs.map(Flat.fromDoc).toList();
            final totalRent = flats.fold<num>(0, (s, f) => s + f.amount);

            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 12, right: 12, top: 12,
                bottom: bottomInset + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Owner: Hamdan Office Owner',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w500
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '💰 Total Rent: ${_currency.format(totalRent)}',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  OutlinedButton.icon(
                    icon: Icon(_expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down),
                    label: Text('Rooms (${flats.length})'),
                    onPressed: () =>
                        setState(() => _expanded = !_expanded),
                  ),
                  const SizedBox(height: 12),

                  if (_expanded)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: flats.length,
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.95,
                      ),
                      itemBuilder: (_, i) => _flatCard(flats[i]),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _flatCard(Flat f) {
    final rentStr = NumberFormat('#,##0.00').format(f.amount);
    final depositStr = NumberFormat('#,##0.00').format(f.securityDeposit ?? 0);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🏢 Room ${f.flatNo}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '👤 ${f.tenantName.isNotEmpty ? f.tenantName : 'Vacant'}',
              style: TextStyle(
                color: f.tenantName.isNotEmpty ? Colors.black : Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            if (f.number != null && f.number!.isNotEmpty)
              Text('📞 ${f.number!}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 4),
            Text('💰 Rent: $rentStr', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 4),
            Text('🛡️ S.D: AED $depositStr', style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

enum ChequeFilter { all, thisMonth, nextMonth }
