// lib/screens/receipt_cheques/receipt_cheques_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'data/receipt_repo.dart';
import 'models/receipt_cheque.dart';
import 'utils/receipt_filters.dart';
import 'services/pdf/receipt_export_service.dart';

import 'widgets/receipt_filters_bar.dart';
import 'widgets/receipt_cheque_row.dart';
import 'widgets/receipt_group_section.dart';
import 'package:kgm_real_estate/screens/shared/widgets/month_overview.dart';
import '../pdc_cheques/utils/pdc_filters.dart' show ChequeView;

class ReceiptChequesScreen extends StatefulWidget {
  const ReceiptChequesScreen({super.key});

  @override
  State<ReceiptChequesScreen> createState() => _ReceiptChequesScreenState();
}

class _ReceiptChequesScreenState extends State<ReceiptChequesScreen> {
  final _repo = ReceiptRepo();
  final _filters = ReceiptFilters();
  final _pdf = ReceiptExportService();
  ChequeView _view = ChequeView.list;
  String _userRole = 'user';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final snap = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    setState(() => _userRole = (snap.data()?['role'] ?? 'user').toString());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Cheques'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'export') {
                final data = await _repo.getOnce();
                final filtered = data.where(_filters.matches).toList();
                await _pdf.export(filtered);
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(value: 'export', child: Text('Export PDF')),
            ],
          ),
        ],
      ),
      body: StreamBuilder<List<ReceiptCheque>>(
        stream: _repo.streamAll(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final all = snap.data!;
          final filtered = all.where(_filters.matches).toList();
          final isAdmin = _userRole == 'admin';

          final projects = all.map((e) => e.project).where((e) => e.isNotEmpty).toSet().toList()..sort();
          final banks = all.map((e) => e.bank).where((e) => e.isNotEmpty).toSet().toList()..sort();
          final unpaidTotal = filtered.where((c) => !c.isPaid).fold<num>(0, (s, c) => s + c.amount);

          Widget content;
          if (_view == ChequeView.list) {
            content = ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final c = filtered[i];
                return ReceiptChequeRow(
                  c: c,
                  isAdmin: isAdmin,
                  onTogglePaid: () => _repo.markPaid(c.id, !c.isPaid),
                  onDelete: () => _repo.delete(c.id),
                );
              },
            );
          } else {
            final groups = _filters.group(filtered, _view);
            final entries = groups.entries.toList()
              ..sort((a, b) {
                if (_view == ChequeView.byMonth) {
                  DateTime parse(String s) => DateFormat('MMMM yyyy').parse(s);
                  return parse(a.key).compareTo(parse(b.key));
                } else {
                  return a.key.toLowerCase().compareTo(b.key.toLowerCase());
                }
              });

            content = ListView(
              children: entries.map((e) {
                e.value.sort((a, b) => a.date.compareTo(b.date));
                return ReceiptGroupSection(
                  title: e.key,
                  items: e.value,
                  isAdmin: isAdmin,
                  onTogglePaid: (c, paid) => _repo.markPaid(c.id, paid),
                  onDelete: (c) => _repo.delete(c.id),
                );
              }).toList(),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // View Switch (Scrollable)
                SizedBox(
                  height: 46,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<ChequeView>(
                      style: ButtonStyle(
                        padding: MaterialStatePropertyAll(EdgeInsets.symmetric(horizontal: 10)),
                        visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
                      ),
                      segments: const [
                        ButtonSegment(value: ChequeView.list, icon: Icon(Icons.list_rounded), label: Text('List')),
                        ButtonSegment(value: ChequeView.byProject, icon: Icon(Icons.apartment_rounded), label: Text('Project')),
                        ButtonSegment(value: ChequeView.byBank, icon: Icon(Icons.account_balance), label: Text('Bank')),
                        ButtonSegment(value: ChequeView.byMonth, icon: Icon(Icons.calendar_month), label: Text('Month')),
                      ],
                      selected: {_view},
                      onSelectionChanged: (s) => setState(() => _view = s.first),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Filters
                ReceiptFiltersBar(
                  filters: _filters,
                  projectOptions: projects,
                  bankOptions: banks,
                  setStateWrapper: (fn) => setState(fn),
                ),
                const SizedBox(height: 10),

                // Monthly Overview
                MonthOverview(
                  items: all,
                  getDate: (c) => c.date,
                  getAmount: (c) => c.amount,
                  isPaid: (c) => c.isPaid,
                  onSelect: (range) {
                    setState(() {
                      _filters
                        ..from = range.start
                        ..to = range.end
                        ..status = _filters.status ?? 'unpaid';
                    });
                  },
                ),
                const SizedBox(height: 10),

                // Table header (only for wide screens)
                if (isWide)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: cs.surfaceVariant.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: const [
                        SizedBox(width: 120, child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                        SizedBox(width: 110, child: Text('Cheque No.', style: TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(child: Text('Description', style: TextStyle(fontWeight: FontWeight.bold))),
                        SizedBox(width: 110, child: Text('Bank', style: TextStyle(fontWeight: FontWeight.bold))),
                        SizedBox(width: 140, child: Text('Project', style: TextStyle(fontWeight: FontWeight.bold))),
                        SizedBox(
                          width: 140,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text('Amount', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                        SizedBox(width: 80, child: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                    ),
                  ),
                if (isWide) const SizedBox(height: 6),

                // List content
                Expanded(child: content),

                // Total unpaid
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '💳 Total Unpaid: ${NumberFormat.currency(locale: "en_AE", symbol: "AED ").format(unpaidTotal)}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
