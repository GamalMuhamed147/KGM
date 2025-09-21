// file: lib/screens/petty_cash_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PettyCashScreen extends StatefulWidget {
  const PettyCashScreen({super.key});

  @override
  State<PettyCashScreen> createState() => _PettyCashScreenState();
}

class _PettyCashScreenState extends State<PettyCashScreen> {
  final _currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
  final _dateFmt = DateFormat('d MMM yyyy');
  final _monthFmt = DateFormat('MMMM yyyy');

  bool _showAmounts = true;
  String? _userRole;

  // Filtering
  List<String> _months = [];
  String? _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedMonth = _monthFmt.format(DateTime.now());
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // لو عندك role بالـ uid بدلاً من email، بدّل الاستعلام هنا
    final q = await FirebaseFirestore.instance
        .collection('users')
        .where('email', isEqualTo: user.email)
        .limit(1)
        .get();

    if (q.docs.isNotEmpty) {
      setState(() => _userRole = (q.docs.first['role'] as String?)?.toLowerCase());
    }
  }

  String _fmtMoney(num? v) => _showAmounts ? _currency.format((v ?? 0).toDouble()) : '••••';

  // ===== Add/Edit dialog =====
  Future<void> _showEntryDialog({QueryDocumentSnapshot? doc}) async {
    final isEdit = doc != null;
    final data = isEdit ? doc!.data() as Map<String, dynamic> : {};
    final descCtrl = TextEditingController(text: (data['description'] ?? '') as String);
    final amtCtrl = TextEditingController(
        text: isEdit ? ((data['amount'] as num).toString()) : '');
    String type = (data['type'] ?? 'debit') as String; // debit = Income, credit = Expense
    DateTime date = isEdit
        ? (data['date'] as Timestamp).toDate()
        : DateTime.now();

    final cs = Theme.of(context).colorScheme;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSt) => AlertDialog(
          title: Text(isEdit ? 'Edit Entry' : 'Add New Entry'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixIcon: Icon(Icons.numbers_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: type,
                  items: const [
                    DropdownMenuItem(value: 'debit', child: Text('Income')),
                    DropdownMenuItem(value: 'credit', child: Text('Expense')),
                  ],
                  onChanged: (v) => setSt(() => type = v ?? 'debit'),
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    prefixIcon: Icon(Icons.swap_vert_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setSt(() => date = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_dateFmt.format(date)),
                        const Icon(Icons.edit_calendar_outlined, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final desc = descCtrl.text.trim();
                final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                if (desc.isEmpty || amt <= 0) return;

                final entryData = {
                  'description': desc,
                  'amount': amt,
                  'type': type,
                  'date': Timestamp.fromDate(date),
                };

                if (isEdit) {
                  await doc!.reference.update(entryData);
                } else {
                  await FirebaseFirestore.instance
                      .collection('petty_cash')
                      .add(entryData);
                }
                if (mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // ===== BUILD =====
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        title: Text('Petty Cash',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: _showAmounts ? 'Hide amounts' : 'Show amounts',
            icon: Icon(_showAmounts ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _showAmounts = !_showAmounts),
          ),
        ],
      ),
      floatingActionButton: (_userRole == 'admin' || _userRole == 'administrator')
          ? FloatingActionButton(
        onPressed: () => _showEntryDialog(),
        child: const Icon(Icons.add),
      )
          : null,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('petty_cash')
            .orderBy('date', descending: true)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data!.docs;

          // --- Group by month ---
          final Map<String, List<QueryDocumentSnapshot>> grouped = {};
          for (var doc in docs) {
            final d = (doc['date'] as Timestamp).toDate();
            final key = _monthFmt.format(d);
            grouped.putIfAbsent(key, () => []).add(doc);
          }
          // sort months desc
          final sortedEntries = grouped.entries.toList()
            ..sort((a, b) =>
                _monthFmt.parse(b.key).compareTo(_monthFmt.parse(a.key)));

          _months = sortedEntries.map((e) => e.key).toList();

          // --- Current total up to end of selected month ---
          double grandTotal = 0;
          DateTime? endOfMonth;
          if (_selectedMonth != null) {
            final dt = _monthFmt.parse(_selectedMonth!);
            endOfMonth = DateTime(dt.year, dt.month + 1, 0, 23, 59, 59);
          }
          for (final d in docs) {
            final m = d.data() as Map<String, dynamic>;
            final date = (m['date'] as Timestamp).toDate();
            if (endOfMonth != null && date.isAfter(endOfMonth)) continue;
            final amt = (m['amount'] as num?)?.toDouble() ?? 0;
            final typ = (m['type'] as String? ?? 'debit');
            grandTotal += (typ == 'debit' ? amt : -amt);
          }

          // --- cumulative per month (for “Balance:” pill) ---
          final Map<String, double> cumulativeByMonth = {};
          double running = 0;
          for (final entry in sortedEntries.reversed) {
            double inAmt = 0, outAmt = 0;
            for (final d in entry.value) {
              final m = d.data() as Map<String, dynamic>;
              final v = (m['amount'] as num?)?.toDouble() ?? 0;
              (m['type'] == 'debit') ? inAmt += v : outAmt += v;
            }
            running += (inAmt - outAmt);
            cumulativeByMonth[entry.key] = running;
          }

          // --- Filtered months for list ---
          final displayed = _selectedMonth == null
              ? sortedEntries
              : sortedEntries.where((e) => e.key == _selectedMonth).toList();

          return CustomScrollView(
            slivers: [
              // Month chips
              if (_months.length > 1)
                SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: _months.map((m) {
                        final sel = _selectedMonth == m;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(m),
                            selected: sel,
                            onSelected: (_) =>
                                setState(() => _selectedMonth = sel ? null : m),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

              // Balance card
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                sliver: SliverToBoxAdapter(
                  child: _BalanceCard(
                    valueText: _fmtMoney(grandTotal),
                    positive: grandTotal >= 0,
                  ),
                ),
              ),

              // Months list
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, idx) {
                    final entry = displayed[idx];
                    final monthDocs = entry.value;

                    double inAmt = 0, outAmt = 0;
                    for (final d in monthDocs) {
                      final m = d.data() as Map<String, dynamic>;
                      final v = (m['amount'] as num?)?.toDouble() ?? 0;
                      (m['type'] == 'debit') ? inAmt += v : outAmt += v;
                    }
                    final bal = cumulativeByMonth[entry.key] ?? 0;

                    return Padding(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: _MonthCard(
                        title: entry.key,
                        inText: _fmtMoney(inAmt),
                        outText: _fmtMoney(outAmt),
                        balanceText: _fmtMoney(bal),
                        balancePositive: bal >= 0,
                        children: monthDocs.map((doc) {
                          final m = doc.data() as Map<String, dynamic>;
                          final desc = (m['description'] as String?) ?? '';
                          final amt = (m['amount'] as num?)?.toDouble() ?? 0;
                          final typ = (m['type'] as String? ?? 'debit');
                          final date = (m['date'] as Timestamp).toDate();
                          final isIncome = typ == 'debit';

                          return _EntryTile(
                            icon: isIncome
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            iconTonal: isIncome,
                            title: desc,
                            subtitle: _dateFmt.format(date),
                            amountText: _fmtMoney(amt.abs()),
                            isIncome: isIncome,
                            canEdit: (_userRole == 'admin' ||
                                _userRole == 'administrator'),
                            onEdit: () => _showEntryDialog(doc: doc),
                            onDelete: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: const Text('Confirm Delete'),
                                  content: const Text(
                                      'Are you sure you want to delete this entry?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm == true) await doc.reference.delete();
                            },
                          );
                        }).toList(),
                      ),
                    );
                  },
                  childCount: displayed.length,
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 28)),
            ],
          );
        },
      ),
    );
  }
}

// ================= UI pieces =================

class _BalanceCard extends StatelessWidget {
  final String valueText;
  final bool positive;
  const _BalanceCard({required this.valueText, required this.positive});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = positive ? cs.primaryContainer : cs.errorContainer;
    final fg = positive ? cs.onPrimaryContainer : cs.onErrorContainer;

    return Card(
      elevation: 0,
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: (positive ? cs.primary : cs.error).withOpacity(.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: fg.withOpacity(.2),
              child: Icon(
                positive ? Icons.account_balance_wallet_outlined : Icons.report_outlined,
                color: fg,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Current Balance',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: fg, fontWeight: FontWeight.w700),
              ),
            ),
            Text(valueText,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: fg, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _MonthCard extends StatefulWidget {
  final String title;
  final String inText;
  final String outText;
  final String balanceText;
  final bool balancePositive;
  final List<Widget> children;

  const _MonthCard({
    required this.title,
    required this.inText,
    required this.outText,
    required this.balanceText,
    required this.balancePositive,
    required this.children,
  });

  @override
  State<_MonthCard> createState() => _MonthCardState();
}

class _MonthCardState extends State<_MonthCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: cs.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _Pill(icon: Icons.south_west_rounded, label: 'In', value: widget.inText),
                            _Pill(icon: Icons.north_east_rounded, label: 'Out', value: widget.outText),
                            _Pill(
                              icon: Icons.balance_outlined,
                              label: 'Balance',
                              value: widget.balanceText,
                              positive: widget.balancePositive,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) const Divider(height: 1),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(children: widget.children),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool? positive;
  const _Pill({required this.icon, required this.label, required this.value, this.positive});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = cs.secondaryContainer;
    final fg = cs.onSecondaryContainer;

    final altBg = (positive == null)
        ? bg
        : (positive! ? cs.primaryContainer : cs.errorContainer);
    final altFg = (positive == null)
        ? fg
        : (positive! ? cs.onPrimaryContainer : cs.onErrorContainer);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: altBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: altFg),
        const SizedBox(width: 6),
        Text('$label: ', style: TextStyle(color: altFg, fontWeight: FontWeight.w600)),
        Text(value, style: TextStyle(color: altFg)),
      ]),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final IconData icon;
  final bool iconTonal; // true for income, false for expense
  final String title;
  final String subtitle;
  final String amountText;
  final bool isIncome;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _EntryTile({
    required this.icon,
    required this.iconTonal,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.isIncome,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: iconTonal ? cs.primaryContainer : cs.errorContainer,
        child: Icon(icon, color: iconTonal ? cs.onPrimaryContainer : cs.onErrorContainer),
      ),
      title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            amountText,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: isIncome ? cs.primary : cs.error,
            ),
          ),
          if (canEdit) ...[
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}
