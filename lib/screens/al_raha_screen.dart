import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/flat.dart';

class AlRahaScreen extends StatefulWidget {
  const AlRahaScreen({super.key});

  @override
  State<AlRahaScreen> createState() => _AlRahaScreenState();
}

class _AlRahaScreenState extends State<AlRahaScreen> with TickerProviderStateMixin {
  static final _flatsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Al_Raha')
      .collection('flats');

  static final _chequesQuery = FirebaseFirestore.instance
      .collection('PDC_Cheques')
      .where('project', isEqualTo: 'Al Raha')
      .where('paid', isEqualTo: false);

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  bool _expanded = false;
  ChequeFilter _filter = ChequeFilter.all;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Al Raha • Project')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsRef.orderBy('endDate').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final flats = snap.data!.docs.map(Flat.fromDoc).toList();
          final totalRent = flats.fold<num>(0, (s, f) => s + f.amount);
          final totalDeposit = flats.fold<num>(0, (s, f) => s + f.securityDeposit);

          final thisMonthFlats = flats.where((f) =>
          f.endDate?.year == now.year && f.endDate?.month == now.month).toList();
          final nextMonthFlats = flats.where((f) =>
          f.endDate?.year == next.year && f.endDate?.month == next.month).toList();

          final showChequeWarnings = StreamBuilder<QuerySnapshot>(
            stream: _chequesQuery.snapshots(),
            builder: (ctx, chequeSnap) {
              if (!chequeSnap.hasData) return const SizedBox.shrink();

              final allCheques = chequeSnap.data!.docs
                  .map((d) => d.data() as Map<String, dynamic>)
                  .toList();

              final now = DateTime.now();
              final currentMonth = DateTime(now.year, now.month);
              final nextMonth = DateTime(now.year, now.month + 1);

              final overdueCheques = allCheques.where((c) {
                final date = (c['date'] as Timestamp).toDate();
                final chequeMonth = DateTime(date.year, date.month);
                return chequeMonth.isBefore(currentMonth) || chequeMonth == currentMonth;
              }).toList();

              final nextMonthCheques = allCheques.where((c) {
                final date = (c['date'] as Timestamp).toDate();
                final chequeMonth = DateTime(date.year, date.month);
                return chequeMonth == nextMonth;
              }).toList();

              final widgets = <Widget>[];

              if (overdueCheques.isNotEmpty) {
                final total = overdueCheques.fold<num>(0, (s, chq) => s + (chq['amount'] ?? 0));
                widgets.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _warningBanner(
                      'You have ${overdueCheques.length} unpaid cheque${overdueCheques.length > 1 ? 's' : ''} totaling ${_currency.format(total)}',
                      Colors.red[100]!, Colors.red[700]!,
                    ),
                  ),
                );
              }

              if (nextMonthCheques.isNotEmpty) {
                final total = nextMonthCheques.fold<num>(0, (s, chq) => s + (chq['amount'] ?? 0));
                widgets.add(
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _warningBanner(
                      'Next month you have ${nextMonthCheques.length} cheque${nextMonthCheques.length > 1 ? 's' : ''} totaling ${_currency.format(total)}',
                      Colors.blue[100]!, Colors.blue[700]!,
                    ),
                  ),
                );
              }

              return Column(children: widgets);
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
                showChequeWarnings,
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
                  Text('🖐️ Pay this month: ${_currency.format(monthTotal)}',
                      style: const TextStyle(fontSize: 14)),
                if (nextTotal > 0)
                  Text('🖐️ Pay next month: ${_currency.format(nextTotal)}',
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


  List<Map<String, dynamic>> _applyFilter(List<Map<String, dynamic>> list, DateTime now, DateTime next) {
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

  Widget _flatItem(Flat f) {
    final period = '${f.startDate != null ? DateFormat('d MMM yyyy').format(f.startDate!) : 'N/A'} ~ ${f.endDate != null ? DateFormat('d MMM yyyy').format(f.endDate!) : 'N/A'}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('👤 Tenant: ${f.tenantName}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('🚪 Flat No: ${f.flatNo}'),
          const SizedBox(height: 4),
          Text('🗓 $period'),
          const SizedBox(height: 4),
          Text('💰 Rent: ${_currency.format(f.amount)}'),
          Text('🔐 S.D: ${_currency.format(f.securityDeposit)}'),
          if ((f.contractUrl.isNotEmpty) ||
              (f.chequesUrl.isNotEmpty)) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (f.contractUrl.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(f.contractUrl),
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('Contract'),
                  ),
                if (f.contractUrl.isNotEmpty && f.chequesUrl.isNotEmpty)
                  const SizedBox(width: 8),
                if (f.chequesUrl.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => _openUrl(f.chequesUrl),
                    icon: const Icon(Icons.receipt_long, size: 18),
                    label: const Text('Cheques'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

enum ChequeFilter { all, thisMonth, nextMonth }
