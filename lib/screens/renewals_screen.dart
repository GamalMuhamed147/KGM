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
  final _monthFmt = DateFormat('MMMM yyyy');
  final _flatsSnap =
  FirebaseFirestore.instance.collectionGroup('flats').snapshots();

  String? _selectedMonth;
  String? _selectedProjectForDetails;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _selectedMonth = _monthFmt.format(DateTime(today.year, today.month, 1));
  }

  String _projectName(DocumentReference ref) =>
      ref.parent.parent!.id.replaceAll('_', ' ');

  // -------- Status helpers --------
  Color _statusColor(DateTime end) {
    final today = DateTime.now();
    final days = end
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days < 0) return Colors.red;
    if (days <= 7) return Colors.orange;
    if (days <= 31) return Colors.blue;
    return Colors.green;
  }

  String _statusText(DateTime end) {
    final today = DateTime.now();
    final days = end
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (days < 0) return 'Expired';
    if (days == 0) return 'Due today';
    if (days == 1) return 'Due tomorrow';
    if (days <= 7) return 'Due in $days days';
    if (days <= 31) return 'Next month';
    return 'Upcoming';
  }

  // -------- Reusable pieces --------
  Widget _emptyState(String title,
      {String? subtitle, IconData icon = Icons.inbox_outlined}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(title,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _skeletonCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      height: 78,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }

  // -------- Item widgets --------
  Widget _flatCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final tenant = (d['tenantName'] ?? '—').toString();
    final flatNo = (d['flatNo'] ?? '—').toString();

    final amountRaw = d['amount'];
    final amount = amountRaw is num
        ? amountRaw.toDouble()
        : (double.tryParse(amountRaw?.toString() ?? '') ?? 0.0);

    final ts = d['endDate'];
    if (ts is! Timestamp) return const SizedBox.shrink();
    final endDate = ts.toDate();

    final project = _projectName(doc.reference);
    final color = _statusColor(endDate);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
              color: Colors.black12.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3))
        ],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Leading
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [
                color.withOpacity(.85),
                color.withOpacity(.55),
              ]),
            ),
            child: const Icon(Icons.apartment_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),

          // Title + subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tenant,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text('Flat $flatNo • $project',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.grey.shade600, fontSize: 12.5)),
              ],
            ),
          ),

          // Trailing
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_currency.format(amount),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14.5)),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event, size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(_dateFmt.format(endDate),
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade700)),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(.12),
                  border: Border.all(color: color.withOpacity(.4)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(_statusText(endDate),
                    style: TextStyle(
                        color: color,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Fixed-size, unified project card (so all projects look identical)
  Widget _projectCard(String name, int count) {
    final isSelected = _selectedProjectForDetails == name;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedProjectForDetails = isSelected ? null : name;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeInOut,
        width: 170,
        height: 110, // fixed height to unify cards like "Al Menhaly Building"
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade50 : Colors.grey.shade100,
          border:
          Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.domain_rounded,
                  size: 18, color: isSelected ? Colors.blue : Colors.black87),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.blue : Colors.black87,
                  ),
                ),
              ),
            ]),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? Colors.blue : Colors.black87,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count ${count == 1 ? "Unit" : "Units"}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHorizontalProjectCards(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> flats) {
    final perProject = <String, int>{};
    for (var doc in flats) {
      final project = _projectName(doc.reference);
      perProject[project] = (perProject[project] ?? 0) + 1;
    }

    if (perProject.isEmpty) {
      return _emptyState('No projects this month',
          subtitle: 'Choose a different month to see renewals.');
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children:
        perProject.entries.map((e) => _projectCard(e.key, e.value)).toList(),
      ),
    );
  }

  // -------- Build --------
  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final monthLabels = List.generate(6, (i) {
      final dt = DateTime(today.year, today.month + i, 1);
      return _monthFmt.format(dt);
    });

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Contract Renewals'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _flatsSnap
            .map((s) => s as QuerySnapshot<Map<String, dynamic>>),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return ListView.builder(
                itemCount: 6, itemBuilder: (_, __) => _skeletonCard());
          }
          if (!snap.hasData) {
            return _emptyState('No data',
                subtitle: 'There is no data available right now.');
          }

          final rawDocs = snap.data!.docs
              .where((e) => e.data().containsKey('endDate'))
              .toList();

          // Upcoming only
          final upcoming = rawDocs
              .where((d) {
            final ts = d.data()['endDate'];
            if (ts is! Timestamp) return false;
            return ts.toDate().isAfter(today);
          })
              .toList()
            ..sort((a, b) => (a.data()['endDate'] as Timestamp)
                .toDate()
                .compareTo(
                (b.data()['endDate'] as Timestamp).toDate()));

          // Group by month
          final byMonth =
          <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
          for (var doc in upcoming) {
            final key = _monthFmt
                .format((doc.data()['endDate'] as Timestamp).toDate());
            byMonth.putIfAbsent(key, () => []).add(doc);
          }

          // Available months intersected with next 6 labels
          final availableMonths = monthLabels
              .where((m) => (byMonth[m]?.isNotEmpty ?? false))
              .toList();

          // Selected month flats
          final selectedFlats =
          (_selectedMonth != null && byMonth.containsKey(_selectedMonth!))
              ? byMonth[_selectedMonth!]!
              : <QueryDocumentSnapshot<Map<String, dynamic>>>[];

          // Filter by selected project
          final projectFlats = (_selectedProjectForDetails != null)
              ? selectedFlats
              .where((doc) =>
          _projectName(doc.reference) ==
              _selectedProjectForDetails)
              .toList()
              : <QueryDocumentSnapshot<Map<String, dynamic>>>[];

          // Expired
          final expiredFlats = rawDocs
              .where((d) {
            final ts = d.data()['endDate'];
            if (ts is! Timestamp) return false;
            return ts.toDate().isBefore(today);
          })
              .toList()
            ..sort((a, b) => (b.data()['endDate'] as Timestamp)
                .toDate()
                .compareTo(
                (a.data()['endDate'] as Timestamp).toDate()));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Month chips (counts)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: availableMonths.map((label) {
                    final count = byMonth[label]!.length;
                    final isSelected = _selectedMonth == label;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('$label ($count)'),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            _selectedMonth = isSelected ? null : label;
                            _selectedProjectForDetails = null;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Project cards for selected month
              if (_selectedMonth != null) ...[
                const SizedBox(height: 4),
                _buildHorizontalProjectCards(selectedFlats),
              ],

              const SizedBox(height: 8),

              // Scrollable content
              Expanded(
                child: ListView(
                  children: [
                    // Expired section
                    if (expiredFlats.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Theme(
                          data: Theme.of(context)
                              .copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            initiallyExpanded: false,
                            tilePadding:
                            const EdgeInsets.symmetric(horizontal: 8),
                            title: Row(
                              children: [
                                const Icon(Icons.report_gmailerrorred_rounded,
                                    color: Colors.red),
                                const SizedBox(width: 8),
                                Text('Expired Contracts',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Colors.red.shade700)),
                              ],
                            ),
                            children: expiredFlats.map(_flatCard).toList(),
                          ),
                        ),
                      ),

                    const SizedBox(height: 8),

                    // Selected project details (within selected month)
                    if (_selectedProjectForDetails != null &&
                        projectFlats.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        child: Text(
                          '$_selectedProjectForDetails • ${_selectedMonth!}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    if (_selectedProjectForDetails != null &&
                        projectFlats.isNotEmpty)
                      ...projectFlats.map(_flatCard).toList(),

                    if (_selectedProjectForDetails != null &&
                        projectFlats.isEmpty)
                      _emptyState('No units for this project',
                          subtitle:
                          'There are no renewals for this project in the selected month.'),

                    if (_selectedMonth == null && expiredFlats.isEmpty)
                      _emptyState('Pick a month',
                          subtitle:
                          'Choose a month from the top bar to view upcoming contracts.'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
