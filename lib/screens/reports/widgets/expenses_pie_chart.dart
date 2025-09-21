import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ExpensesPieChart extends StatefulWidget {
  final String projectId;
  final String monthId;

  const ExpensesPieChart({
    super.key,
    required this.projectId,
    required this.monthId,
  });

  @override
  State<ExpensesPieChart> createState() => _ExpensesPieChartState();
}

class _ExpensesPieChartState extends State<ExpensesPieChart> {
  int _touchedIndex = -1;

  num _numOrZero(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    if (v is String) return num.tryParse(v) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 0);

    final query = FirebaseFirestore.instance
        .collection('Project_Expenses')
        .doc(widget.projectId)
        .collection(widget.monthId);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _shell(context);
        }

        final docs = snap.data?.docs ?? [];
        final Map<String, double> byCat = {};
        double total = 0;
        for (final d in docs) {
          final amt = _numOrZero(d.data()['amount']).toDouble();
          total += amt;
          final cat = (d.data()['category'] ?? 'Uncategorized').toString();
          byCat[cat] = (byCat[cat] ?? 0) + amt;
        }
        if (byCat.isEmpty) return _empty(context);

        final palette = <Color>[
          const Color(0xFF3B82F6), // blue
          const Color(0xFF10B981), // emerald
          const Color(0xFFF59E0B), // amber
          const Color(0xFF8B5CF6), // violet
          const Color(0xFFEF4444), // red
          const Color(0xFF06B6D4), // cyan
          const Color(0xFFA855F7), // purple
          const Color(0xFFEC4899), // pink
          const Color(0xFF14B8A6), // teal
          const Color(0xFF84CC16), // lime
        ];

        final entries = byCat.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        List<PieChartSectionData> sections = [];
        for (var i = 0; i < entries.length; i++) {
          final e = entries[i];
          final isTouched = i == _touchedIndex;
          final pct = total == 0 ? 0 : (e.value / total * 100);
          sections.add(
            PieChartSectionData(
              value: e.value,
              color: palette[i % palette.length],
              radius: isTouched ? 72 : 64,
              title: '${pct.toStringAsFixed(0)}%',
              titleStyle: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
              badgePositionPercentageOffset: .98,
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outlineVariant),
            boxShadow: [
              BoxShadow(
                blurRadius: 16,
                offset: const Offset(0, 6),
                color: cs.shadow.withOpacity(0.06),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Expenses by Category',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Expanded(
                child: Row(
                  children: [
                    // Donut
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              pieTouchData: PieTouchData(
                                touchCallback:
                                    (FlTouchEvent event, pieTouchResponse) {
                                  if (!event.isInterestedForInteractions ||
                                      pieTouchResponse == null ||
                                      pieTouchResponse.touchedSection == null) {
                                    setState(() => _touchedIndex = -1);
                                    return;
                                  }
                                  setState(() => _touchedIndex = pieTouchResponse
                                      .touchedSection!
                                      .touchedSectionIndex);
                                },
                              ),
                              sectionsSpace: 2,
                              centerSpaceRadius: 50,
                              sections: sections,
                            ),
                          ),
                          // Center label (Total)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Total',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(color: cs.onSurfaceVariant)),
                              const SizedBox(height: 2),
                              Text(currency.format(total),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Legend
                    Expanded(
                      child: ListView.separated(
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final e = entries[i];
                          final color = palette[i % palette.length];
                          final pct =
                          total == 0 ? 0 : (e.value / total * 100);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: cs.outlineVariant.withOpacity(.6)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    e.key,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                    Theme.of(context).textTheme.labelLarge,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${pct.toStringAsFixed(0)}%',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                      color: cs.onSurfaceVariant),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  NumberFormat.compactCurrency(
                                      symbol: 'AED ', decimalDigits: 0)
                                      .format(e.value),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                      color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _shell(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _empty(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: const Center(child: Text('No expenses to display.')),
    );
  }
}
