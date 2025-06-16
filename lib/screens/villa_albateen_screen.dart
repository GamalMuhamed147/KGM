import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'flat.dart'; // تأكد من المسار الصحيح

class VillaAlbateenScreen extends StatefulWidget {
  const VillaAlbateenScreen({super.key});

  @override
  State<VillaAlbateenScreen> createState() => _VillaAlbateenScreenState();
}

class _VillaAlbateenScreenState extends State<VillaAlbateenScreen>
    with TickerProviderStateMixin {
  final _flatsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Villa_AlBateen')
      .collection('flats');

  final _chequesQuery = FirebaseFirestore.instance
      .collection('PDC_Cheques')
      .where('project', isEqualTo: 'Villa Al Bateen')
      .where('paid', isEqualTo: false);

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  bool _expanded = true;
  ChequeFilter _filter = ChequeFilter.all;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Villa AlBateen • Project')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsRef.snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final flats = snap.data!.docs.map(Flat.fromDoc).toList();
          final totalRent = flats.fold<num>(0, (s, f) => s + f.amount);
          final totalDeposit = flats.fold<num>(0, (s, f) => s + f.securityDeposit);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                /*──── Summary Card ────*/
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Owner: ADCP',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 6),
                        Text('💰 Total Rent: ${_currency.format(totalRent)}',
                            style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('🔐 Total Deposit: ${_currency.format(totalDeposit)}',
                            style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                /*──── Toggle Grid ────*/
                OutlinedButton.icon(
                  icon: Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
                  label: Text('Studios (${flats.length})'),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
                const SizedBox(height: 12),

                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: _expanded
                      ? GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: flats.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.4,
                    ),
                    itemBuilder: (_, i) => _flatCard(flats[i]),
                  )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),

                /*──── Cheques Card ────*/
                _chequesCard(now, next),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _flatCard(Flat f) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🏠 Studio ${f.flatNo}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('👤 ${f.tenantName.isNotEmpty ? f.tenantName : 'Vacant'}',
                style: TextStyle(color: f.tenantName.isNotEmpty ? Colors.black : Colors.grey)),
            const Spacer(),
            Text('💰 Rent: ${_currency.format(f.amount)}'),
            Text('🔐 Deposit: ${_currency.format(f.securityDeposit)}'),
          ],
        ),
      ),
    );
  }

  Widget _chequesCard(DateTime now, DateTime next) {
    return Card(
      color: Colors.green[50],
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: StreamBuilder<QuerySnapshot>(
          stream: _chequesQuery.snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  CircularProgressIndicator(strokeWidth: 2),
                  SizedBox(width: 8),
                  Text('Loading cheques…'),
                ],
              );
            }

            final allCheques = snap.data!.docs
                .map((d) => d.data() as Map<String, dynamic>)
                .toList();

            final monthTotal = _sumForMonth(allCheques, now.year, now.month);
            final nextTotal = _sumForMonth(allCheques, next.year, next.month);
            final cheques = _applyFilter(allCheques, now, next);

            cheques.sort((a, b) => (a['date'] as Timestamp).compareTo(b['date'] as Timestamp));
            final totalAmount = cheques.fold<num>(0, (s, c) => s + (c['amount'] ?? 0));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('💳 Total PDC Cheques: ${_currency.format(totalAmount)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                if (monthTotal > 0 || nextTotal > 0) const SizedBox(height: 6),
                if (monthTotal > 0)
                  Text('👉 Pay this month: ${_currency.format(monthTotal)}',
                      style: const TextStyle(fontSize: 14)),
                if (nextTotal > 0)
                  Text('👉 Pay next month: ${_currency.format(nextTotal)}',
                      style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _filterChip('This Month', ChequeFilter.thisMonth),
                    const SizedBox(width: 8),
                    _filterChip('Next Month', ChequeFilter.nextMonth),
                    const Spacer(),
                    IconButton(
                      onPressed: () => setState(() => _filter = ChequeFilter.all),
                      tooltip: 'Reset filter',
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: const [
                    Expanded(flex: 2, child: Text('Date', style: TextStyle(fontWeight: FontWeight.w600))),
                    Expanded(flex: 5, child: Text('Description', style: TextStyle(fontWeight: FontWeight.w600))),
                    Expanded(flex: 3, child: Text('Amount', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w600))),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 3 * 60.0,
                  child: ListView.separated(
                    itemCount: cheques.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final chq = cheques[i];
                      final date = (chq['date'] as Timestamp).toDate();
                      final desc = chq['description'] ?? '';
                      final amt = chq['amount'] ?? 0;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(flex: 2, child: Text(DateFormat.yMMMd().format(date))),
                                Expanded(flex: 3, child: Text(_currency.format(amt), textAlign: TextAlign.end)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(desc),
                          ],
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
    );
  }

  Widget _filterChip(String label, ChequeFilter val) {
    final selected = _filter == val;
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(20, 32),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        side: BorderSide(color: selected ? Colors.green : Colors.grey.shade400),
      ),
      onPressed: () => setState(() => _filter = val),
      child: Text(label,
          style: TextStyle(color: selected ? Colors.green[800] : Colors.black87)),
    );
  }

  num _sumForMonth(List<Map<String, dynamic>> list, int y, int m) {
    return list.fold<num>(0, (s, c) {
      final d = (c['date'] as Timestamp).toDate();
      return d.year == y && d.month == m ? s + (c['amount'] ?? 0) : s;
    });
  }

  List<Map<String, dynamic>> _applyFilter(
      List<Map<String, dynamic>> list, DateTime now, DateTime next) {
    if (_filter == ChequeFilter.thisMonth) {
      return list.where((c) {
        final d = (c['date'] as Timestamp).toDate();
        return d.year == now.year && d.month == now.month;
      }).toList();
    }
    if (_filter == ChequeFilter.nextMonth) {
      return list.where((c) {
        final d = (c['date'] as Timestamp).toDate();
        return d.year == next.year && d.month == next.month;
      }).toList();
    }
    return list;
  }
}

enum ChequeFilter { all, thisMonth, nextMonth }