import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/reports/utils/formatters.dart';

class IncomeListSheet extends StatefulWidget {
  final String projectId;
  final String monthId;

  const IncomeListSheet({
    super.key,
    required this.projectId,
    required this.monthId,
  });

  @override
  State<IncomeListSheet> createState() => _IncomeListSheetState();
}

class _IncomeListSheetState extends State<IncomeListSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  num _numOrZero(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    if (v is String) return num.tryParse(v) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 0);
    final cs = Theme.of(context).colorScheme;

    final query = FirebaseFirestore.instance
        .collection('Rent_Collection')
        .doc(widget.projectId)
        .collection(widget.monthId);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.payments_outlined),
                const SizedBox(width: 8),
                Text(
                  'Income • ${prettyProject(widget.projectId)} • ${widget.monthId}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Divider(color: cs.outlineVariant),
            const SizedBox(height: 8),

            // Search
            TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Filter by flat or tenant...',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // Stream list
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: query.snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return const Center(child: Text('No income records found.'));
                  }

                  final docs = snap.data!.docs;

                  // Aggregate by flat
                  final Map<String, _IncomeAgg> byFlat = {};
                  for (final d in docs) {
                    final m = d.data();
                    final flat = (m['flatNo'] ?? d.id).toString();
                    final tenant = (m['tenantName'] ?? '').toString();

                    final paid = _numOrZero(m['amountPaid'] ?? m['paid']);
                    final amount = _numOrZero(m['amount']); // optional

                    final agg = byFlat.putIfAbsent(
                      flat,
                          () => _IncomeAgg(flatNo: flat, tenantName: tenant),
                    );
                    agg.paid += paid;
                    // خُذ أول amount > 0 كقيمة متوقعة للشقة
                    if (amount > 0 && agg.amount == 0) agg.amount = amount;
                  }

                  // Filter
                  final q = _searchCtrl.text.trim().toLowerCase();
                  var rows = byFlat.values.toList();
                  if (q.isNotEmpty) {
                    rows = rows.where((r) {
                      return r.flatNo.toLowerCase().contains(q) ||
                          r.tenantName.toLowerCase().contains(q);
                    }).toList();
                  }

                  // Sort by flat asc
                  rows.sort((a, b) => a.flatNo.compareTo(b.flatNo));

                  // Totals
                  final totalPaid =
                  rows.fold<num>(0, (sum, r) => sum + r.paid);

                  return Column(
                    children: [
                      // Summary row
                      Row(
                        children: [
                          Container(
                            margin: const EdgeInsets.only(right: 8, bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest,
                              border: Border.all(color: cs.outlineVariant),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Flats: ${rows.length}',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.only(right: 8, bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest,
                              border: Border.all(color: cs.outlineVariant),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Total Paid: ${currency.format(totalPaid)}',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 1),

                      // List
                      Expanded(
                        child: ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, __) =>
                              Divider(color: cs.outlineVariant, height: 1),
                          itemBuilder: (context, i) {
                            final r = rows[i];
                            final remain = (r.amount > 0) ? (r.amount - r.paid) : null;

                            return ListTile(
                              leading: const Icon(Icons.apartment_rounded),
                              title: Text(
                                r.tenantName.isEmpty
                                    ? 'Flat ${r.flatNo}'
                                    : 'Flat ${r.flatNo} — ${r.tenantName}',
                              ),
                              subtitle: r.amount > 0
                                  ? Text('Amount: ${currency.format(r.amount)}'
                                  '${remain != null ? ' • Remaining: ${currency.format(remain)}' : ''}')
                                  : const Text(''),
                              trailing: Text(
                                currency.format(r.paid),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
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
          ],
        ),
      ),
    );
  }
}

class _IncomeAgg {
  final String flatNo;
  String tenantName;
  num paid;
  num amount;
  _IncomeAgg({
    required this.flatNo,
    this.tenantName = '',
    this.paid = 0,
    this.amount = 0,
  });
}
