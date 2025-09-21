import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/reports/utils/formatters.dart';


class ExpensesListSheet extends StatelessWidget {
  final String projectId;
  final String monthId;

  const ExpensesListSheet({
    super.key,
    required this.projectId,
    required this.monthId,
  });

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
        .collection('Project_Expenses')
        .doc(projectId)
        .collection(monthId)
        .orderBy('date', descending: true);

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
                const Icon(Icons.payments),
                const SizedBox(width: 8),
                Text(
                  'Expenses • ${prettyProject(projectId)} • $monthId',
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

            // Stream list
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: query.snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return const Center(child: Text('No expenses found.'));
                  }

                  final docs = snap.data!.docs;

                  // totals per category + grand total
                  num total = 0;
                  final Map<String, num> byCat = {};
                  for (final d in docs) {
                    final data = d.data();
                    final amt = _numOrZero(data['amount']);
                    total += amt;
                    final cat = (data['category'] ?? 'Uncategorized').toString();
                    byCat[cat] = (byCat[cat] ?? 0) + amt;
                  }

                  return Column(
                    children: [
                      // category chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: byCat.entries.map((e) {
                            return Container(
                              margin: const EdgeInsets.only(right: 8, bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                border: Border.all(color: cs.outlineVariant),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Text(e.key,
                                      style:
                                      Theme.of(context).textTheme.labelLarge),
                                  const SizedBox(width: 6),
                                  Text(currency.format(e.value),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                          color: cs.onSurfaceVariant)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      // grand total
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(
                              right: 4, left: 4, bottom: 8),
                          child: Text(
                            'Total: ${currency.format(total)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const Divider(height: 1),

                      // list
                      Expanded(
                        child: ListView.separated(
                          itemCount: docs.length,
                          separatorBuilder: (_, __) =>
                              Divider(color: cs.outlineVariant, height: 1),
                          itemBuilder: (context, i) {
                            final data = docs[i].data();
                            final cat =
                            (data['category'] ?? 'Uncategorized').toString();
                            final amt = _numOrZero(data['amount']);
                            final note = (data['note'] ?? '').toString();
                            final ts = data['date'];
                            DateTime? when;
                            if (ts is Timestamp) when = ts.toDate();
                            final whenStr = when != null
                                ? DateFormat('dd MMM yyyy').format(when)
                                : '';

                            return ListTile(
                              leading: const Icon(Icons.label),
                              title: Text(cat),
                              subtitle: Text(
                                [if (whenStr.isNotEmpty) whenStr, note]
                                    .where((e) => e.isNotEmpty)
                                    .join(' • '),
                              ),
                              trailing: Text(currency.format(amt),
                                  style:
                                  Theme.of(context).textTheme.titleMedium),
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
