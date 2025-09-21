import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/mbz_flat_model.dart';
import 'flat_detail_screen.dart';

class ElectraBuildingScreen extends StatefulWidget {
  const ElectraBuildingScreen({super.key});

  @override
  State<ElectraBuildingScreen> createState() => _ElectraBuildingScreenState();
}

class _ElectraBuildingScreenState extends State<ElectraBuildingScreen>
    with TickerProviderStateMixin {
  static final _flatsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Electra_Building')
      .collection('flats');

  static final _pdcChequesQuery = FirebaseFirestore.instance
      .collection('PDC_Cheques')
      .where('project', isEqualTo: 'Electra Building')
      .where('paid', isEqualTo: false);

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  bool _expanded = false;
  ChequeFilter _pdcFilter = ChequeFilter.all;
  bool _showPdcDetails = false;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String searchText = '';

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      appBar: AppBar(title: const Text('Electra Building • Project')),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsRef.orderBy('endDate').snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final flats = snap.data!.docs.map(MbzFlat.fromDoc).toList()
            ..sort((a, b) => a.flatNo.compareTo(b.flatNo));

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

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (thisMonthFlats.isNotEmpty)
                  _warningBanner(
                    '${thisMonthFlats.length} contract${thisMonthFlats.length > 1 ? 's' : ''} need renewal this month',
                    Colors.blue[100]!,
                    Colors.blue[700]!,
                  ),
                if (nextMonthFlats.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _warningBanner(
                      '${nextMonthFlats.length} contract${nextMonthFlats.length > 1 ? 's' : ''} need renewal next month',
                      Colors.blue[100]!,
                      Colors.blue[700]!,
                    ),
                  ),
                if (thisMonthFlats.isNotEmpty || nextMonthFlats.isNotEmpty)
                  const SizedBox(height: 12),

                StreamBuilder<QuerySnapshot>(
                  stream: _pdcChequesQuery.snapshots(),
                  builder: (ctx, chequeSnap) {
                    if (!chequeSnap.hasData) return const SizedBox.shrink();
                    final all = chequeSnap.data!.docs
                        .map((d) => d.data() as Map<String, dynamic>)
                        .toList();
                    final current = all.where((chq) {
                      final d = (chq['date'] as Timestamp).toDate();
                      return d.year == now.year && d.month == now.month;
                    }).toList();
                    final upcoming = all.where((chq) {
                      final d = (chq['date'] as Timestamp).toDate();
                      return d.year == next.year && d.month == next.month;
                    }).toList();

                    final widgets = <Widget>[];
                    if (current.isNotEmpty) {
                      final sum = current.fold<num>(0, (s, ch) => s + (ch['amount'] ?? 0));
                      widgets.add(_warningBanner(
                        'You have ${current.length} PDC cheque${current.length > 1 ? 's' : ''} to pay this month totaling ${_currency.format(sum)}',
                        Colors.red[100]!,
                        Colors.red[700]!,
                      ));
                    }
                    if (upcoming.isNotEmpty) {
                      final sum = upcoming.fold<num>(0, (s, ch) => s + (ch['amount'] ?? 0));
                      widgets.add(Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _warningBanner(
                          'You have ${upcoming.length} PDC cheque${upcoming.length > 1 ? 's' : ''} to pay next month totaling ${_currency.format(sum)}',
                          Colors.red[100]!,
                          Colors.red[700]!,
                        ),
                      ));
                    }
                    return widgets.isEmpty ? const SizedBox.shrink() : Column(children: widgets);
                  },
                ),
                const SizedBox(height: 12),

                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Owner: ADCP', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 6),
                        Text('💰 Total Rent: ${_currency.format(totalRent)}', style: const TextStyle(fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('🔐 Total S.D: ${_currency.format(totalDeposit)}', style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                _buildChequesCard(_pdcChequesQuery, _pdcFilter, (f) => setState(() => _pdcFilter = f), 'PDC Cheques', now, next, true),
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
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          focusNode: _focusNode,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: 'Search Flat Number',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: searchText.isNotEmpty
                                ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                FocusScope.of(context).unfocus();
                                setState(() => searchText = '');
                              },
                            )
                                : null,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onChanged: (value) {
                            setState(() => searchText = value.trim());
                          },
                        ),
                        const SizedBox(height: 12),
                        Builder(
                          builder: (_) {
                            final filteredFlats = searchText.isEmpty
                                ? flats
                                : flats.where((f) => f.flatNo.contains(searchText)).toList();

                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredFlats.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1,
                              ),
                              itemBuilder: (context, index) {
                                final flat = filteredFlats[index];
                                final displayTitle = flat.flatNo;
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => FlatDetailScreen(
                                          flat: flat,
                                          projectId: 'Electra_Building',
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
                                    child: Text(
                                      displayTitle,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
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

  Widget _buildChequesCard(Query chequesQuery, ChequeFilter filter, void Function(ChequeFilter) onFilterChange, String title, DateTime now, DateTime next, bool isPDC) {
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
                    Text('📈 $title: ${_currency.format(total)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    IconButton(
                      icon: Icon(_showPdcDetails ? Icons.expand_less : Icons.expand_more),
                      onPressed: () {
                        setState(() => _showPdcDetails = !_showPdcDetails);
                      },
                    )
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
                if (_showPdcDetails)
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
        return d.year == next.year && d.month == next.month;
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
