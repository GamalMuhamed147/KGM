import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/flat.dart';
import 'package:url_launcher/url_launcher.dart';

class HamdanSultanScreen extends StatefulWidget {
  const HamdanSultanScreen({super.key});

  @override
  State<HamdanSultanScreen> createState() => _HamdanSultanScreenState();
}

class _HamdanSultanScreenState extends State<HamdanSultanScreen>
    with TickerProviderStateMixin {
  /*──────── Firestore refs ────────*/
  static final _flatsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Hamdan_Sultan')
      .collection('flats');

  static final _chequesQuery = FirebaseFirestore.instance
      .collection('PDC_Cheques')
      .where('project', isEqualTo: 'Hamdan Sultan')
      .where('paid',   isEqualTo: false);

  /*──────── state ────────*/
  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  bool _expanded   = false;
  ChequeFilter _filter = ChequeFilter.all;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Hamdan Sultan • Project')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsRef.orderBy('endDate').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          /*──────── Flats basic data ────────*/
          final flats = snap.data!.docs.map(Flat.fromDoc).toList();
          final totalRent    = flats.fold<num>(0, (s, f) => s + f.amount);
          final totalDeposit = flats.fold<num>(0, (s, f) => s + f.securityDeposit);

          // تنبيهات التجديد
          final thisMonthFlats = flats.where((f) =>
          f.endDate != null &&
              f.endDate!.year == now.year && f.endDate!.month == now.month).toList();

          final nextMonthFlats = flats.where((f) =>
          f.endDate != null &&
              f.endDate!.year == next.year && f.endDate!.month == next.month).toList();

          final showChequeWarning = StreamBuilder<QuerySnapshot>(
            stream: _chequesQuery.snapshots(),
            builder: (ctx, chequeSnap) {
              if (!chequeSnap.hasData) return const SizedBox.shrink();

              final nextMonth = DateTime(now.year, now.month + 1);
              final cheques = chequeSnap.data!.docs
                  .map((d) => d.data() as Map<String, dynamic>)
                  .where((chq) {
                final d = (chq['date'] as Timestamp).toDate();
                return d.year == nextMonth.year && d.month == nextMonth.month;
              }).toList();

              final total = cheques.fold<num>(0, (s, chq) => s + (chq['amount'] ?? 0));

              if (cheques.isEmpty) return const SizedBox.shrink();

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _warningBanner(
                  'You have ${cheques.length} cheque${cheques.length > 1 ? 's' : ''} to pay in '
                      '${DateFormat('MMMM yyyy').format(nextMonth)} totaling ${_currency.format(total)}',
                  Colors.red[100]!, Colors.red[700]!,
                ),
              );
            },
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (thisMonthFlats.isNotEmpty)
                  _warningBanner(
                    '${thisMonthFlats.length} Flat${thisMonthFlats.length > 1 ? 's' : ''} need to renew this month'
                        ' (${DateFormat('MMMM yyyy').format(now)})',
                    Colors.orange[100]!, Colors.orange[700]!,
                  ),
                if (nextMonthFlats.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _warningBanner(
                      '${nextMonthFlats.length} Flat${nextMonthFlats.length > 1 ? 's' : ''} need to renew next month'
                          ' (${DateFormat('MMMM yyyy').format(next)})',
                      Colors.blue[100]!, Colors.blue[700]!,
                    ),
                  ),
                if (thisMonthFlats.isNotEmpty || nextMonthFlats.isNotEmpty)
                  const SizedBox(height: 12),
                showChequeWarning,
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Owner: Sultan Dahi Sultan Maasam Al Hemeiri',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                        ),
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
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
                  label: Text('Flats Details (${flats.length})'),
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
                const SizedBox(height: 10),
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: _expanded
                      ? SizedBox(
                    height: 3 * 100.0,
                    child: ListView.separated(
                      itemCount: flats.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) => _flatItem(flats[i]),
                    ),
                  )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 10),
                _chequesCard(now, next),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _warningBanner(String text, Color bg, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: iconColor),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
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

            var allCheques = snap.data!.docs
                .map((d) => d.data() as Map<String, dynamic>)
                .toList();

            final monthTotal = _sumForMonth(allCheques, now.year,  now.month);
            final nextTotal  = _sumForMonth(allCheques, next.year, next.month);

            final cheques = _applyFilter(allCheques, now, next);

            cheques.sort((a, b) => (a['date'] as Timestamp)
                .compareTo(b['date'] as Timestamp));

            final totalAmount =
            cheques.fold<num>(0, (s, c) => s + (c['amount'] ?? 0));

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
                      final chq  = cheques[i];
                      final date = (chq['date'] as Timestamp).toDate();
                      final desc = chq['description'] ?? '';
                      final amt  = chq['amount'] ?? 0;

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

  num _sumForMonth(List<Map<String, dynamic>> list, int y, int m) {
    return list.fold<num>(0, (s, c) {
      final d = (c['date'] as Timestamp).toDate();
      return d.year == y && d.month == m ? s + (c['amount'] ?? 0) : s;
    });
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
    return list; // All
  }

  Widget _flatItem(Flat f) {
    final period = f.startDate != null && f.endDate != null
        ? '${DateFormat('d MMM yyyy').format(f.startDate!)} ~ ${DateFormat('d MMM yyyy').format(f.endDate!)}'
        : 'No contract period';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('👤 Tenant: ${f.tenantName}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('🚪 Flat No: ${f.flatNo}'),
          const SizedBox(height: 4),
          Text('📅 $period'),
          const SizedBox(height: 4),
          Text('💰 Rent: ${_currency.format(f.amount)}'),
          Text('🔐 S.D: ${_currency.format(f.securityDeposit)}'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (f.contractUrl != null && f.contractUrl!.isNotEmpty)
                OutlinedButton.icon(
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Contract'),
                  onPressed: () {
                    launchUrl(Uri.parse(f.contractUrl!), mode: LaunchMode.externalApplication);
                  },
                ),
              if (f.chequesUrl != null && f.chequesUrl!.isNotEmpty)
                OutlinedButton.icon(
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Cheques'),
                  onPressed: () {
                    launchUrl(Uri.parse(f.chequesUrl!), mode: LaunchMode.externalApplication);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }


}

enum ChequeFilter { all, thisMonth, nextMonth }
