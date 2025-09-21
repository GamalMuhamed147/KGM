// lib/screens/pdc_cheques/pdc_cheques_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/data/pdc_repo.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/models/pdc_cheque.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/services/pdf/pdc_export_service.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/utils/pdc_filters.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/widgets/pdc_filters_bar.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/widgets/pdc_cheque_row.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/widgets/pdc_group_section.dart';
import 'package:kgm_real_estate/screens/shared/widgets/month_overview.dart';

class PdcChequesScreen extends StatefulWidget {
  const PdcChequesScreen({super.key});

  @override
  State<PdcChequesScreen> createState() => _PdcChequesScreenState();
}

class _PdcChequesScreenState extends State<PdcChequesScreen> {
  final _repo = PdcRepo();
  final _filters = PdcFilters(); // default = unpaid
  final _pdf = PdcExportService();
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
    final isSmall = MediaQuery.of(context).size.width < 750;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PDC Cheques'),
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
      body: StreamBuilder<List<PdcCheque>>(
        stream: _repo.streamAll(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!;
          final filtered = all.where(_filters.matches).toList();

          final projects = all.map((e) => e.project).where((e) => e.isNotEmpty).toSet().toList()..sort();
          final banks = all.map((e) => e.bank).where((e) => e.isNotEmpty).toSet().toList()..sort();
          final unpaidTotal = filtered.where((c) => !c.paid).fold<num>(0, (s, c) => s + c.amount);
          final isAdmin = _userRole == 'admin';

          Widget content;
          if (_view == ChequeView.list) {
            content = ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 6),
              itemBuilder: (_, i) {
                final c = filtered[i];
                return PdcChequeRow(
                  c: c,
                  isAdmin: isAdmin,
                  onTogglePaid: () => _repo.markPaid(c.id, !c.paid),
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
              children: entries
                  .map((e) => PdcGroupSection(
                title: e.key,
                items: (e.value..sort((a, b) => a.date.compareTo(b.date))),
                isAdmin: isAdmin,
                onTogglePaid: (c, paid) => _repo.markPaid(c.id, paid),
                onDelete: (c) => _repo.delete(c.id),
              ))
                  .toList(),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // View switch (scrollable to prevent breaking text)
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
                        ButtonSegment(
                          value: ChequeView.list,
                          icon: Icon(Icons.list_rounded),
                          label: Text('List'),
                        ),
                        ButtonSegment(
                          value: ChequeView.byProject,
                          icon: Icon(Icons.apartment_rounded),
                          label: Text('Project'),
                        ),
                        ButtonSegment(
                          value: ChequeView.byBank,
                          icon: Icon(Icons.account_balance),
                          label: Text('Bank'),
                        ),
                        ButtonSegment(
                          value: ChequeView.byMonth,
                          icon: Icon(Icons.calendar_month),
                          label: Text('Month'),
                        ),
                      ],
                      selected: {_view},
                      onSelectionChanged: (s) => setState(() => _view = s.first),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Filters
                PdcFiltersBar(
                  filters: _filters,
                  projectOptions: projects,
                  bankOptions: banks,
                  setStateWrapper: (fn) => setState(fn),
                ),
                const SizedBox(height: 10),

                // Overview
                MonthOverview(
                  items: all,
                  getDate: (c) => c.date,
                  getAmount: (c) => c.amount,
                  isPaid: (c) => c.paid,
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

                // ===== Header + Content =====
                if (_view == ChequeView.list && !isSmall)
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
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
                        const SizedBox(height: 6),
                        Expanded(child: content),
                      ],
                    ),
                  )
                else
                  Expanded(child: content),

                const SizedBox(height: 10),

                // Total pinned
                Container(
                  width: double.infinity,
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
