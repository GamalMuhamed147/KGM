import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/mbz_flat_model.dart';
import 'mbz_flat_detail_screen.dart';

class MbzBuildingScreen extends StatefulWidget {
  const MbzBuildingScreen({super.key});

  @override
  State<MbzBuildingScreen> createState() => _MbzBuildingScreenState();
}

class _MbzBuildingScreenState extends State<MbzBuildingScreen>
    with TickerProviderStateMixin {
  static final _flatsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('MBZ_Building')
      .collection('flats');

  static final _chequesQuery = FirebaseFirestore.instance
      .collection('Receipt_Cheques')
      .where('project', isEqualTo: 'MBZ Building')
      .where('isPaid', isEqualTo: false);

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  bool _expanded = false;
  ChequeFilter _filter = ChequeFilter.all;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      appBar: AppBar(title: const Text('MBZ Building • Project')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsRef.orderBy('endDate').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final flats = snap.data!.docs.map(MbzFlat.fromDoc).toList();
          final totalRent = flats.fold<num>(0, (s, f) => s + f.amount);
          final totalDeposit = flats.fold<num>(0, (s, f) => s + f.securityDeposit);

          final thisMonthFlats = flats.where((f) =>
          f.endDate != null &&
              f.endDate!.year == now.year &&
              f.endDate!.month == now.month).toList();

          final nextMonthFlats = flats.where((f) =>
          f.endDate != null &&
              f.endDate!.year == next.year &&
              f.endDate!.month == next.month).toList();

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

              final total = cheques.fold<num>(0, (s, chq) => s + (chq['amount'] as num));

              if (cheques.isEmpty) return const SizedBox.shrink();

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _warningBanner(
                  'You have ${cheques.length} cheque${cheques.length > 1 ? 's' : ''} to receive in '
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
                          'Owner: MBZ Owner Name',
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
                const SizedBox(height: 12),
                _chequesCard(now, next),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: Colors.purple),
                  label: Text('Flats Details (${flats.length})', style: const TextStyle(color: Colors.purple)),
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
                                builder: (_) => MbzFlatDetailScreen(flat: flat),
                              ),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'Flat No\n${flat.flatNo}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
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

  String _filterText() {
    switch (_filter) {
      case ChequeFilter.thisMonth:
        return 'This Month';
      case ChequeFilter.nextMonth:
        return 'Next Month';
      default:
        return 'All';
    }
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

            final cheques = _applyFilter(allCheques, now, next);
            cheques.sort((a, b) =>
                (a['date'] as Timestamp).compareTo(b['date'] as Timestamp));

            final totalAmount =
            cheques.fold<num>(0, (s, c) => s + (c['amount'] as num));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => setState(() => _filter = ChequeFilter.thisMonth),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.blue.shade800,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          backgroundColor: Colors.transparent,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          surfaceTintColor: Colors.transparent,
                        ),
                        child: const Text('This Month', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => setState(() => _filter = ChequeFilter.nextMonth),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.purple.shade800,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          backgroundColor: Colors.transparent,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          surfaceTintColor: Colors.transparent,
                        ),
                        child: const Text('Next Month', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _filter = ChequeFilter.all),
                      icon: Icon(Icons.refresh, color: Colors.red.shade300),
                      tooltip: 'Reset filter',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '💳 Total Cheques (${_filterText()}): ${_currency.format(totalAmount)}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (cheques.isNotEmpty)
                  SizedBox(
                    height: 220,
                    child: ListView.separated(
                      itemCount: cheques.length,
                      itemBuilder: (context, index) {
                        final chq = cheques[index];
                        final date = (chq['date'] as Timestamp).toDate();
                        final formattedDate = DateFormat('dd-MMM-yyyy').format(date);
                        final chequeNo = chq['chequeNo']?.toString() ?? 'N/A';
                        final amount = chq['amount'] ?? 0;
                        final description = chq['description']?.toString() ?? '-';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('📅 Date: $formattedDate', style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 2),
                            Text('💵 Amount: ${_currency.format(amount)}', style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 2),
                            Text('🔢 Cheque No: $chequeNo', style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 2),
                            Text('📝 $description', style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
                          ],
                        );
                      },
                      separatorBuilder: (_, __) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Divider(color: Colors.grey.shade300),
                      ),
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
}

enum ChequeFilter { all, thisMonth, nextMonth }
