import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

class AddDepositScreen extends StatefulWidget {
  final String projectId;
  /// monthId in "yyyy_MM" e.g. 2025_09
  final String monthId;
  /// Total amount that should be deposited (to compute Remaining)
  final num amount;

  const AddDepositScreen({
    super.key,
    required this.projectId,
    required this.monthId,
    required this.amount,
  });

  @override
  State<AddDepositScreen> createState() => _AddDepositScreenState();
}

class _AddDepositScreenState extends State<AddDepositScreen> {
  final currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
  String? userRole;

  @override
  void initState() {
    super.initState();
    _getUserRole();
  }

  Future<void> _getUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc =
    await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    if (doc.exists) {
      setState(() => userRole = (doc.data() ?? const {})['role']);
    }
  }

  String prettyMonth(String monthId) {
    try {
      final parts = monthId.split('_');
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final dt = DateTime(year, month);
      return DateFormat('MMMM yyyy').format(dt);
    } catch (_) {
      return monthId;
    }
  }

  Query<Map<String, dynamic>> get _depositsQuery => FirebaseFirestore.instance
      .collection('Rent_Collection')
      .doc(widget.projectId)
      .collection('deposits')
      .where('month', isEqualTo: widget.monthId)
      .orderBy('date', descending: true);

  Future<void> _createDeposit({
    required num amount,
    required DateTime date,
    required String bank,
    required String method,
    String? notes,
  }) async {
    await FirebaseFirestore.instance
        .collection('Rent_Collection')
        .doc(widget.projectId)
        .collection('deposits')
        .add({
      'amount': amount,
      'date': date,
      'bank': bank,
      'method': method,
      'notes': (notes ?? '').trim(),
      'month': widget.monthId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _deleteDeposit(String depositId) async {
    await FirebaseFirestore.instance
        .collection('Rent_Collection')
        .doc(widget.projectId)
        .collection('deposits')
        .doc(depositId)
        .delete();
  }

  void _openAddDepositSheet() {
    final formKey = GlobalKey<FormState>();
    final amountCtrl =
    TextEditingController(text: widget.amount.toStringAsFixed(2));
    final notesCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String bank = 'RAK Bank';
    String method = 'Deposit';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset + 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Add Deposit',
                    style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountCtrl,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: 'AED ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final n = num.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setState(() => selectedDate = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Deposit Date',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: bank,
                  decoration: const InputDecoration(
                    labelText: 'Bank',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.account_balance),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'RAK Bank', child: Text('RAK Bank')),
                    DropdownMenuItem(value: 'ADCB', child: Text('ADCB')),
                  ],
                  onChanged: (v) => bank = v ?? bank,
                ),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Method', style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Deposit', label: Text('Deposit')),
                        ButtonSegment(value: 'Transfer', label: Text('Transfer')),
                      ],
                      selected: {method},
                      onSelectionChanged: (s) => method = s.first,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('Save'),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final amt =
                              num.tryParse(amountCtrl.text.trim()) ?? 0;
                          await _createDeposit(
                            amount: amt,
                            date: selectedDate,
                            bank: bank,
                            method: method,
                            notes: notesCtrl.text,
                          );
                          if (mounted) Navigator.pop(ctx);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summaryHeader(
      BuildContext context, {
        required num target,
        required num deposited,
      }) {
    final remaining = (target - deposited);
    final rc = remaining <= 0 ? 0 : remaining;

    // ألوان هيدر جديدة (تدرّج أزرق/رمادي أنيق)
    const Color start = Color(0xFF1F2A44);
    const Color end = Color(0xFF8A93A4);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Left: Month + subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(prettyMonth(widget.monthId),
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    )),
                const SizedBox(height: 6),
                Text(
                  'Deposits Overview',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chipStat('Deposited', currency.format(deposited)),
                    _chipStat('Remaining', currency.format(rc)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Right: Icon circle
          const CircleAvatar(
            radius: 26,
            backgroundColor: Color(0xFF2E3A55),
            child: Icon(Icons.account_balance_wallet, size: 28, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _chipStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
        boxShadow: const [
          BoxShadow(
            blurRadius: 6,
            offset: Offset(0, 2),
            color: Color(0x22000000),
          )
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              )),
          Text(value),
        ],
      ),
    );
  }

  Widget _depositTile({
    required BuildContext context,
    required String id,
    required Map<String, dynamic> data,
  }) {
    // Safe date parse
    DateTime date;
    final rawDate = data['date'];
    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is DateTime) {
      date = rawDate;
    } else {
      date = DateTime.now();
    }
    final amount = (data['amount'] is num) ? data['amount'] as num : 0;
    final bank = (data['bank'] ?? '-') as String;
    final method = (data['method'] ?? '-') as String;
    final notes = (data['notes'] ?? '') as String?;

    final tile = ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.payments, color: Colors.white),
        backgroundColor: Color(0xFF2E3A55),
      ),
      title: Text(currency.format(amount),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${DateFormat('dd MMM yyyy').format(date)} • $bank / $method'),
          if (notes != null && notes.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                notes,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
        ],
      ),
      trailing: (userRole == 'admin')
          ? PopupMenuButton<String>(
        onSelected: (v) async {
          if (v == 'delete') {
            final ok = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Delete deposit?'),
                content: const Text(
                    'This action cannot be undone. Are you sure?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete')),
                ],
              ),
            );
            if (ok == true) {
              await _deleteDeposit(id);
            }
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete_outline),
                SizedBox(width: 8),
                Text('Delete'),
              ],
            ),
          ),
        ],
      )
          : null,
    );

    if (userRole == 'admin') {
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Dismissible(
          key: ValueKey(id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Delete deposit?'),
                content:
                const Text('This action cannot be undone. Are you sure?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete')),
                ],
              ),
            );
            return ok ?? false;
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            color: Colors.red.withOpacity(0.1),
            child: const Icon(Icons.delete, color: Colors.red),
          ),
          onDismissed: (_) async => _deleteDeposit(id),
          child: tile,
        ),
      );
    }
    return Card(margin: const EdgeInsets.symmetric(vertical: 6), child: tile);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('Deposits'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Text(
                prettyMonth(widget.monthId),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _depositsQuery.snapshots(),
        builder: (context, snap) {
          final docs = snap.data?.docs ?? [];
          num deposited = 0;
          for (final d in docs) {
            final v = d.data()['amount'];
            if (v is num) deposited += v;
          }

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: _summaryHeader(
                    context,
                    target: widget.amount,
                    deposited: deposited,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                sliver: SliverToBoxAdapter(
                  child: _listSection(snap),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: (userRole == 'admin')
          ? FloatingActionButton.extended(
        onPressed: _openAddDepositSheet,
        icon: const Icon(Icons.add),
        label: const Text('Add Deposit'),
      )
          : null,
    );
  }

  Widget _listSection(
      AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snap,
      ) {
    if (snap.connectionState == ConnectionState.waiting) {
      return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: CircularProgressIndicator(),
          ));
    }
    if (snap.hasError) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error: ${snap.error}'),
      );
    }
    final docs = snap.data?.docs ?? [];
    if (docs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: _emptyState(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Deposits for ${prettyMonth(widget.monthId)}',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ListView.builder(
          itemCount: docs.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (_, i) {
            final doc = docs[i];
            return _depositTile(
              context: context,
              id: doc.id,
              data: doc.data(),
            );
          },
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.inbox_outlined, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No deposits yet for ${prettyMonth(widget.monthId)}.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
