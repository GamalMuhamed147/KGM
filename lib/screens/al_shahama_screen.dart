import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/mbz_flat_model.dart';
import 'flat_detail_screen.dart';

class AlShahamaScreen extends StatefulWidget {
  const AlShahamaScreen({super.key});

  @override
  State<AlShahamaScreen> createState() => _AlShahamaScreenState();
}

class _AlShahamaScreenState extends State<AlShahamaScreen> with TickerProviderStateMixin {
  static final _shopsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Al_Shahama')
      .collection('flats');

  static final _receiptChequesQuery = FirebaseFirestore.instance
      .collection('Receipt_Cheques')
      .where('project', isEqualTo: 'Al Shahama')
      .where('isPaid', isEqualTo: false);

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  bool _expanded = false;
  ChequeFilter _receiptFilter = ChequeFilter.all;
  bool _showReceiptDetails = true;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Al Shahama • Project')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _shopsRef.orderBy('endDate').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final flats = snap.data!.docs.map(MbzFlat.fromDoc).toList();
          flats.sort((a, b) => a.flatNo.compareTo(b.flatNo));
          final totalRent = flats.fold<num>(0, (s, f) => s + f.amount);
          final totalDeposit = flats.fold<num>(0, (s, f) => s + f.securityDeposit);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Owner: Al Shahama Owner Name',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 6),
                        Text('💰 Total Rent: ${_currency.format(totalRent)}',
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('🔐 Total S.D: ${_currency.format(totalDeposit)}',
                            style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                _buildChequesCard(_receiptChequesQuery, _receiptFilter, (f) => setState(() => _receiptFilter = f), 'Receipt Cheques', now, next),
                const SizedBox(height: 16),

                OutlinedButton.icon(
                  icon: Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: Colors.purple),
                  label: Text('Shops Details (${flats.length})', style: const TextStyle(color: Colors.purple)),
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                    side: BorderSide(color: Colors.purple.shade200),
                    backgroundColor: Colors.purple.shade50,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  ),
                ),
                if (_expanded)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: flats.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1,
                      ),
                      itemBuilder: (context, index) {
                        final flat = flats[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FlatDetailScreen(
                                  flat: flat,
                                  projectId: 'Al_Shahama',
                                ),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text('Shop No\n${flat.flatNo}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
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

  Widget _buildChequesCard(Query chequesQuery, ChequeFilter filter, void Function(ChequeFilter) onFilterChange, String title, DateTime now, DateTime next) {
    return Card(
      elevation: 1,
      color: const Color(0xFFDFF5E3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: StreamBuilder<QuerySnapshot>(
          stream: chequesQuery.snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final cheques = snap.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();
            final filtered = _applyFilter(cheques, filter, now, next)
              ..sort((a, b) {
                final da = (a['date'] as Timestamp).toDate();
                final db = (b['date'] as Timestamp).toDate();
                return da.compareTo(db);
              });
            final total = filtered.fold<num>(0, (s, c) => s + (c['amount'] ?? 0));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '📈 $title: ${_currency.format(total)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),
                Row(
                  children: [
                    _filterChip('This Month', ChequeFilter.thisMonth, filter, onFilterChange),
                    const SizedBox(width: 8),
                    _filterChip('Next Month', ChequeFilter.nextMonth, filter, onFilterChange),
                    const Spacer(),
                    IconButton(icon: const Icon(Icons.refresh), onPressed: () => onFilterChange(ChequeFilter.all)),
                  ],
                ),
                const SizedBox(height: 10),
                if (_showReceiptDetails)
                  filtered.isNotEmpty
                      ? SizedBox(
                    height: 3 * 80.0,
                    child: ListView.separated(
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final chq = filtered[i];
                        final date = (chq['date'] as Timestamp).toDate();
                        final chequeNo = chq['chequeNo']?.toString() ?? 'N/A';
                        final amount = chq['amount'] ?? 0;
                        final desc = chq['description'] ?? '-';
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('🗓️ Date: ${DateFormat.yMMMd().format(date)}'),
                            Text('💵 Amount: ${_currency.format(amount)}'),
                            Text('🔹 Cheque No: $chequeNo'),
                            Text('📄 $desc', style: const TextStyle(fontStyle: FontStyle.italic)),
                          ],
                        );
                      },
                      separatorBuilder: (_, __) => const Divider(height: 16),
                    ),
                  )
                      : const Text('No cheques available.'),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _filterChip(String label, ChequeFilter val, ChequeFilter group, void Function(ChequeFilter) onTap) {
    final selected = group == val;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: selected ? Colors.green : Colors.grey),
      ),
      onPressed: () => onTap(val),
      child: Text(label, style: TextStyle(color: selected ? Colors.green[800] : Colors.black)),
    );
  }

  List<Map<String, dynamic>> _applyFilter(List<Map<String, dynamic>> list, ChequeFilter filter, DateTime now, DateTime next) {
    if (filter == ChequeFilter.thisMonth) {
      return list.where((c) {
        final d = (c['date'] as Timestamp).toDate();
        return d.year == now.year && d.month == now.month;
      }).toList();
    }
    if (filter == ChequeFilter.nextMonth) {
      return list.where((c) {
        final d = (c['date'] as Timestamp).toDate();
        return d.year == next.year && d.month == next.month;
      }).toList();
    }
    return list;
  }
}

enum ChequeFilter { all, thisMonth, nextMonth }
