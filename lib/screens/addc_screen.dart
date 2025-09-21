// file: lib/screens/addc_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class AddcScreen extends StatefulWidget {
  const AddcScreen({Key? key}) : super(key: key);

  @override
  State<AddcScreen> createState() => _AddcScreenState();
}

class _AddcScreenState extends State<AddcScreen> {
  // Filters
  String _selectedProject = 'All';
  String _selectedStatus = 'All'; // All / Paid / Unpaid

  // Role / identity
  String _currentUserRole = 'viewer';
  String _currentUsername = '';

  // UI options
  bool _showAmounts = true;

  // WhatsApp feedback
  final Map<String, String> _whatsappSentMessages = {};

  final _money = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
  final _dateTime = DateFormat('d MMMM yyyy  hh:mm a');
  final _numFmt = NumberFormat('#,##0.00', 'en_US');

  @override
  void initState() {
    super.initState();
    _loadCurrentUserRole();
  }

  Future<void> _loadCurrentUserRole() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      setState(() {
        _currentUserRole = (data['role'] as String?)?.toLowerCase() ?? 'viewer';
        _currentUsername = (data['username'] ?? data['name'] ?? '').toString();
      });
    } catch (_) {}
  }

  bool get _canEdit =>
      _currentUserRole == 'admin' ||
          _currentUserRole == 'administrator' ||
          _currentUsername.trim().toLowerCase() == 'shoeb';

  Stream<QuerySnapshot> _addcStream() {
    return FirebaseFirestore.instance.collection('ADDC').snapshots();
  }

  String _fmtMoney(num? v) => _showAmounts ? _money.format((v ?? 0).toDouble()) : '••••';

  // ================= Actions =================
  Future<void> _launchPhone(String phone) async {
    if (phone.trim().isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchWhatsApp({
    required String phone,
    required String tenantName,
    required double amount,
    required String accountNumber,
    required String flatNo,
  }) async {
    final msg = (amount > 0)
        ? "Dear $tenantName,\n"
        "This is a reminder that your ADDC bill has a pending amount of AED ${amount.toStringAsFixed(2)} for Flat No. $flatNo.\n"
        "Please arrange the payment at your earliest convenience.\n\n"
        "Thank you.\n\n"
        "KGM Management Team"
        : "Dear $tenantName,\n"
        "Thank you for settling your ADDC bill.\n"
        "We confirm that your balance is now cleared.\n\n"
        "Much appreciated.\n\n"
        "KGM Management Team";

    // Normalize number: remove + and leading 0
    final normalized = phone.replaceAll('+', '').replaceFirst(RegExp(r'^0'), '');
    final url = Uri.parse("https://wa.me/$normalized?text=${Uri.encodeComponent(msg)}");

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      setState(() {
        _whatsappSentMessages[accountNumber] =
        'WhatsApp message sent at ${_dateTime.format(DateTime.now())}';
      });
    }
  }

  // ============== Edit dialog (admin / Shoeb) ==============
  Future<void> _showEditDialog(DocumentSnapshot doc) async {
    final nameController = TextEditingController(text: doc['tenantName']);
    final phoneController = TextEditingController(text: doc['phoneNumber']);
    final accountController = TextEditingController(text: doc['accountNumber']);
    final amountController =
    TextEditingController(text: ((doc['amount'] ?? 0) as num).toString());
    final projectController = TextEditingController(text: doc['project'] ?? '');
    final flatController = TextEditingController(text: doc['flatNo'] ?? '');

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Edit Tenant Info'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Tenant Name', prefixIcon: Icon(Icons.person_outline))),
                const SizedBox(height: 8),
                TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined))),
                const SizedBox(height: 8),
                TextField(controller: accountController, decoration: const InputDecoration(labelText: 'Account Number', prefixIcon: Icon(Icons.confirmation_number_outlined))),
                const SizedBox(height: 8),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount', prefixIcon: Icon(Icons.numbers_outlined)),
                ),
                const SizedBox(height: 8),
                TextField(controller: projectController, decoration: const InputDecoration(labelText: 'Project', prefixIcon: Icon(Icons.business_outlined))),
                const SizedBox(height: 8),
                TextField(controller: flatController, decoration: const InputDecoration(labelText: 'Flat No.', prefixIcon: Icon(Icons.home_work_outlined))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                try {
                  final ref = doc.reference;
                  final fresh = await ref.get();
                  final freshData = (fresh.data() as Map<String, dynamic>)..addAll({
                    'tenantName': nameController.text.trim(),
                    'phoneNumber': phoneController.text.trim(),
                    'accountNumber': accountController.text.trim(),
                    'amount': double.tryParse(amountController.text.trim()) ?? 0,
                    'project': projectController.text.trim(),
                    'flatNo': flatController.text.trim(),
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                  await ref.set(freshData, SetOptions(merge: true));
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tenant info updated successfully')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // ===================== BUILD =====================
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        title: Text('ADDC Tracker',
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
      body: StreamBuilder<QuerySnapshot>(
        stream: _addcStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          // Build project options dynamically
          final projectsSet = <String>{};
          for (final d in docs) {
            final p = (d['project'] ?? '').toString().trim();
            if (p.isNotEmpty) projectsSet.add(p);
          }
          final projects = ['All', ...projectsSet.toList()..sort()];

          // Filter
          List<QueryDocumentSnapshot> filtered = docs.toList();
          if (_selectedProject != 'All') {
            filtered = filtered.where((d) => (d['project'] ?? '') == _selectedProject).toList();
          }
          if (_selectedStatus == 'Paid') {
            filtered = filtered.where((d) => ((d['amount'] ?? 0) as num).toDouble() == 0).toList();
          } else if (_selectedStatus == 'Unpaid') {
            filtered = filtered.where((d) => ((d['amount'] ?? 0) as num).toDouble() > 0).toList();
          }

          // Sort: highest pending first
          filtered.sort((a, b) =>
              ((b['amount'] ?? 0) as num).toDouble().compareTo(((a['amount'] ?? 0) as num).toDouble()));

          // Totals
          final totalPending = filtered.fold<double>(
              0.0, (sum, d) => sum + (((d['amount'] ?? 0) as num).toDouble()));

          return CustomScrollView(
            slivers: [
              // Filters row
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _FilterGroup(
                        label: 'Project',
                        options: projects,
                        selected: _selectedProject,
                        onSelected: (v) => setState(() => _selectedProject = v),
                      ),
                      _FilterGroup(
                        label: 'Status',
                        options: const ['All', 'Paid', 'Unpaid'],
                        selected: _selectedStatus,
                        onSelected: (v) => setState(() => _selectedStatus = v),
                      ),
                    ],
                  ),
                ),
              ),

              // Summary card
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                sliver: SliverToBoxAdapter(
                  child: _SummaryCard(
                    countText: '${filtered.length}',
                    totalText: _fmtMoney(totalPending),
                  ),
                ),
              ),

              // Results list
              SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, i) {
                  final d = filtered[i];
                  final name = (d['tenantName'] ?? '').toString();
                  final acc = (d['accountNumber'] ?? '').toString();
                  final flat = (d['flatNo'] ?? '').toString();
                  final proj = (d['project'] ?? '').toString();
                  final phone = (d['phoneNumber'] ?? '').toString();
                  final amt = ((d['amount'] ?? 0) as num).toDouble();
                  final paid = amt == 0;
                  final updatedAt = d['updatedAt'];
                  String? updatedAtText;
                  if (updatedAt is Timestamp) {
                    updatedAtText = _dateTime.format(updatedAt.toDate());
                  }

                  final waNote = _whatsappSentMessages[acc];

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _TenantCard(
                      paid: paid,
                      title: '$name — $flat',
                      project: proj.isEmpty ? null : proj,
                      account: acc,
                      amountText: _fmtMoney(amt),
                      phone: phone,
                      updatedText: updatedAtText,
                      whatsappNote: waNote,
                      onCall: () => _launchPhone(phone),
                      onWhatsApp: () => _launchWhatsApp(
                        phone: phone,
                        tenantName: name,
                        amount: amt,
                        accountNumber: acc,
                        flatNo: flat,
                      ),
                      onLongPress: _canEdit ? () => _showEditDialog(d) : null,
                    ),
                  );
                },
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // Bottom total bar (tonal)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  child: _BottomTotalBar(totalText: _fmtMoney(totalPending)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ===================== UI widgets =====================

class _FilterGroup extends StatelessWidget {
  final String label;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterGroup({
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(label,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
            ...options.map((o) {
              final sel = o == selected;
              return ChoiceChip(
                label: Text(o),
                selected: sel,
                onSelected: (_) => onSelected(o),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String countText;
  final String totalText;

  const _SummaryCard({required this.countText, required this.totalText});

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
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: cs.primaryContainer,
              child: Icon(Icons.list_alt_outlined, color: cs.onPrimaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _KV('Results', countText),
                  _KV('Total Pending', totalText),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomTotalBar extends StatelessWidget {
  final String totalText;
  const _BottomTotalBar({required this.totalText});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.primary.withOpacity(.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.balance_outlined, color: cs.onPrimaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Total Pending',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              totalText,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: cs.onPrimaryContainer, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  final bool paid;
  final String title;
  final String? project;
  final String account;
  final String amountText;
  final String phone;
  final String? updatedText;
  final String? whatsappNote;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback? onLongPress;

  const _TenantCard({
    required this.paid,
    required this.title,
    required this.project,
    required this.account,
    required this.amountText,
    required this.phone,
    required this.updatedText,
    required this.whatsappNote,
    required this.onCall,
    required this.onWhatsApp,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = cs.surfaceContainerHigh;

    return GestureDetector(
      onLongPress: onLongPress,
      child: Card(
        elevation: 0,
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: paid ? cs.outlineVariant : cs.error.withOpacity(.25),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: paid ? cs.primaryContainer : cs.errorContainer,
                child: Icon(
                  paid ? Icons.check_rounded : Icons.warning_amber_rounded,
                  color: paid ? cs.onPrimaryContainer : cs.onErrorContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + amount
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          amountText,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: paid ? cs.onSurface : cs.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (project != null && project!.isNotEmpty)
                          _Tag(icon: Icons.domain_outlined, text: project!),
                        _Tag(icon: Icons.confirmation_number_outlined, text: 'Acc: $account'),
                        if (phone.isNotEmpty)
                          _Tag(icon: Icons.phone_outlined, text: phone),
                        _Tag(
                          icon: paid ? Icons.verified_outlined : Icons.payments_outlined,
                          text: paid ? 'Paid' : 'Unpaid',
                          positive: paid,
                        ),
                      ],
                    ),
                    if (updatedText != null || whatsappNote != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        [
                          if (updatedText != null) 'Last updated: $updatedText',
                          if (whatsappNote != null) whatsappNote!,
                        ].join('  •  '),
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                children: [
                  IconButton(
                    tooltip: 'Call',
                    icon: const Icon(Icons.phone),
                    onPressed: onCall,
                  ),
                  IconButton(
                    tooltip: 'WhatsApp',
                    icon: const FaIcon(FontAwesomeIcons.whatsapp),
                    onPressed: onWhatsApp,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool? positive;
  const _Tag({required this.icon, required this.text, this.positive});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final bg = (positive == null)
        ? cs.secondaryContainer
        : (positive! ? cs.primaryContainer : cs.errorContainer);
    final fg = (positive == null)
        ? cs.onSecondaryContainer
        : (positive! ? cs.onPrimaryContainer : cs.onErrorContainer);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: fg),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(color: fg)),
      ]),
    );
  }
}

class _KV extends StatelessWidget {
  final String k;
  final String v;
  const _KV(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text('$k: ',
          style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
      Text(v),
    ]);
  }
}
