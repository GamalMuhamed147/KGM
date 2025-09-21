import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/collapsible_section.dart';
import 'add_deposit_screen.dart';

class RentCollectionScreen extends StatefulWidget {
  final String? projectId;
  const RentCollectionScreen({Key? key, this.projectId}) : super(key: key);

  @override
  State<RentCollectionScreen> createState() => _RentCollectionScreenState();
}

enum RentFilter { all, paid, unpaid, partial }
enum FloorFilter { all, m, first, second }

class _RentCollectionScreenState extends State<RentCollectionScreen> {
  List<String> projects = [];
  String? selectedProject;
  String selectedMonth = '2025_07';
  RentFilter filter = RentFilter.all;
  FloorFilter selectedFloor = FloorFilter.all;
  String? userRole;
  List<String> userProjects = [];
  bool loading = true;
  List<String> availableMonths = [];
  num depositedSoFar = 0;

  final currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');

  final Map<FloorFilter, String> floorLabels = {
    FloorFilter.all: 'All Floors',
    FloorFilter.m: 'M Floor',
    FloorFilter.first: '1st Floor',
    FloorFilter.second: '2nd Floor',
  };

  @override
  void initState() {
    super.initState();
    getUserInfo();
  }

  Future<void> getUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => loading = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: user.email)
          .limit(1)
          .get();

      if (doc.docs.isNotEmpty) {
        final data = doc.docs.first.data();
        userRole = data['role'];
        userProjects = List<String>.from(data['projects'] ?? []);
      }

      await _loadProjects(initialProjectId: widget.projectId);
      if (mounted) await loadMonthsFromFirestore();
    } catch (_) {}

    if (mounted) setState(() => loading = false);
  }

  Future<void> _loadProjects({String? initialProjectId}) async {
    final snap =
    await FirebaseFirestore.instance.collection('Rent_Collection').get();
    final allIds = snap.docs.map((d) => d.id).toList();
    List<String> visibleProjects = [];

    if (userRole == 'collector') {
      visibleProjects =
          allIds.where((id) => userProjects.contains(id)).toList();
    } else {
      visibleProjects = allIds;
    }

    if (!mounted) return;

    setState(() {
      projects = visibleProjects;
      selectedProject = initialProjectId != null &&
          visibleProjects.contains(initialProjectId)
          ? initialProjectId
          : (visibleProjects.isNotEmpty ? visibleProjects.first : null);
    });
  }

  Future<void> loadMonthsFromFirestore() async {
    if (selectedProject == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('Rent_Collection')
        .doc(selectedProject)
        .get();

    final data = doc.data();
    if (data != null && data.containsKey('months')) {
      final List<String> months = List<String>.from(data['months']);
      months.sort();
      if (mounted) {
        setState(() {
          availableMonths = months;
          final now = DateTime.now();
          final currentMonth =
              '${now.year}_${now.month.toString().padLeft(2, '0')}';
          selectedMonth = months.contains(currentMonth)
              ? currentMonth
              : months.last;
        });
      }
    }
  }

  bool isFloorFullyPaid(List<QueryDocumentSnapshot> allDocs, String floorName) {
    final floorUnits = allDocs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['floor'] == floorName;
    });
    return floorUnits.every((doc) {
      final d = doc.data() as Map<String, dynamic>;
      final due = ((d['amount'] ?? 0) + (d['carryForward'] ?? 0)) as num;
      final paid = (d['amountPaid'] ?? 0) as num;
      return due > 0 && paid >= due;
    });
  }

  void _showEditPaymentDialog(
      BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rentAmt = (data['amount'] ?? 0).toString();
    final carryAmt = (data['carryForward'] ?? 0).toString();
    final paidAmt = (data['amountPaid'] ?? 0).toString();
    final notes = (data['notes'] ?? '').toString();
    final flatNo = data['flatNo'] ?? '';

    final rentController = TextEditingController(text: rentAmt);
    final carryController = TextEditingController(text: carryAmt);
    final paidController = TextEditingController(text: paidAmt);
    final notesController = TextEditingController(text: notes);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Edit Rent – $flatNo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: rentController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Rent Amount',
                    prefixIcon: Icon(Icons.home),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: carryController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Carry Forward',
                    prefixIcon: Icon(Icons.repeat),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: paidController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount Paid',
                    prefixIcon: Icon(Icons.payment),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    prefixIcon: Icon(Icons.note),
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
            ElevatedButton(
              onPressed: () async {
                final newRent =
                    num.tryParse(rentController.text.trim()) ?? 0;
                final newCarry =
                    num.tryParse(carryController.text.trim()) ?? 0;
                final newPaid =
                    num.tryParse(paidController.text.trim()) ?? 0;
                final newNotes = notesController.text.trim();

                await doc.reference.update({
                  'amount': newRent,
                  'carryForward': newCarry,
                  'amountPaid': newPaid,
                  'notes': newNotes,
                });

                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading || userRole == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (selectedProject == null) {
      return const Scaffold(
        body: Center(
            child: Text('No accessible project assigned to your account.')),
      );
    }

    final rentRef = FirebaseFirestore.instance
        .collection('Rent_Collection')
        .doc(selectedProject)
        .collection(selectedMonth);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: AppBar(
        title: const Text('Monthly Rent Collection'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Dropdowns
            Row(
              children: [
                Expanded(
                  child: _DropdownShell(
                    child: DropdownButton<String>(
                      value: selectedProject,
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      icon:
                      const Icon(Icons.keyboard_arrow_down_rounded),
                      onChanged: (v) async {
                        setState(() => selectedProject = v);
                        await loadMonthsFromFirestore();
                      },
                      items: projects.map((p) {
                        return DropdownMenuItem(
                          value: p,
                          child: Text(
                            p.replaceAll('_', ' '),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DropdownShell(
                    child: DropdownButton<String>(
                      value: selectedMonth,
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      icon:
                      const Icon(Icons.keyboard_arrow_down_rounded),
                      onChanged: (v) async {
                        setState(() => selectedMonth = v!);
                      },
                      items: availableMonths.map((m) {
                        final parts = m.split('_');
                        final year = parts[0];
                        final month = int.parse(parts[1]);
                        final monthName = DateFormat('MMMM')
                            .format(DateTime(0, month));
                        return DropdownMenuItem(
                          value: m,
                          child: Text('$monthName $year'),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', RentFilter.all),
                  const SizedBox(width: 8),
                  _buildFilterChip('Paid', RentFilter.paid),
                  const SizedBox(width: 8),
                  _buildFilterChip('Unpaid', RentFilter.unpaid),
                  const SizedBox(width: 8),
                  _buildFilterChip('Partial', RentFilter.partial),
                ],
              ),
            ),
            const SizedBox(height: 12),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: rentRef.snapshots(),
                builder: (ctx, rentSnap) {
                  if (rentSnap.hasError) {
                    return Center(
                        child: Text('Error: ${rentSnap.error}'));
                  }
                  if (!rentSnap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }

                  final docs = rentSnap.data!.docs;
                  if (docs.isEmpty) {
                    return const Center(
                        child: Text('No data for this month.'));
                  }

                  num floorAmount = 0, floorCarry = 0, floorPaid = 0;
                  final filteredDocs = docs.where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    final amt = (d['amount'] ?? 0) as num;
                    final carry = (d['carryForward'] ?? 0) as num;
                    final paid = (d['amountPaid'] ?? 0) as num;
                    final due = amt + carry;
                    final floor = d['floor'] as String? ?? '';

                    bool matchFilter = switch (filter) {
                      RentFilter.paid => paid >= due && due > 0,
                      RentFilter.unpaid => paid == 0 && due > 0,
                      RentFilter.partial => paid > 0 && paid < due,
                      RentFilter.all => true,
                    };

                    final matchFloor = switch (selectedFloor) {
                      FloorFilter.all => true,
                      FloorFilter.m => floor == 'M Floor',
                      FloorFilter.first => floor == '1st Floor',
                      FloorFilter.second => floor == '2nd Floor',
                    };

                    if (matchFloor) {
                      floorAmount += amt;
                      floorCarry += carry;
                      floorPaid += paid;
                    }

                    return matchFilter && matchFloor;
                  }).toList();

                  final floorRent = floorAmount + floorCarry;
                  final floorBalance = floorRent - floorPaid;
                  final floorRate =
                  floorRent > 0 ? (floorPaid / floorRent) * 100 : 0;

                  return ListView(
                    children: [
                      // Overview
                      CollapsibleSection(
                        title: 'Overview',
                        icon: Icons.dashboard_customize_rounded,
                        initiallyExpanded: false,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                _summaryCard(
                                    'Total Rent',
                                    currency.format(floorRent),
                                    Icons.attach_money),
                                const SizedBox(width: 8),
                                _summaryCard('Paid',
                                    currency.format(floorPaid),
                                    Icons.check_circle),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _summaryCard(
                                    'Balance',
                                    currency.format(floorBalance),
                                    Icons.balance),
                                const SizedBox(width: 8),
                                _summaryCard(
                                    'Rate',
                                    '${floorRate.toStringAsFixed(1)}%',
                                    Icons.percent),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Collection progress
                      CollapsibleSection(
                        title: 'Collection Progress',
                        icon: Icons.trending_up_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (floorRate.clamp(0, 100)) / 100,
                                minHeight: 10,
                                backgroundColor: const Color(0xFFF1F5F9),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${floorRate.toStringAsFixed(1)}% this month',
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),

                      // Need to Deposit
                      CollapsibleSection(
                        title: 'Need to Deposit',
                        icon: Icons.account_balance_wallet_rounded,
                        child: FutureBuilder<QuerySnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('Rent_Collection')
                              .doc(selectedProject)
                              .collection('deposits')
                              .where('month', isEqualTo: selectedMonth)
                              .get(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: CircularProgressIndicator(),
                                  ));
                            }

                            final depositedDocs = snapshot.data!.docs;
                            depositedSoFar = depositedDocs.fold<num>(
                              0,
                                  (sum, doc) =>
                              sum +
                                  ((doc.data()
                                  as Map<String, dynamic>)['amount'] ??
                                      0) as num,
                            );
                            final needToDeposit =
                                floorPaid - depositedSoFar;

                            return Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    currency.format(needToDeposit),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      backgroundColor:
                                      const Color(0xFFECFDF5),
                                      foregroundColor:
                                      const Color(0xFF065F46),
                                      padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(10)),
                                    ),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              AddDepositScreen(
                                                projectId:
                                                selectedProject!,
                                                monthId: selectedMonth,
                                                amount: needToDeposit,
                                              ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.add),
                                    label:
                                    const Text('Log Deposit'),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),

                      // Floors (اختياري)
                      if (selectedProject == 'Hamdan_Offices')
                        CollapsibleSection(
                          title: 'Floors',
                          icon: Icons.apartment_rounded,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: FloorFilter.values.map((floor) {
                                final isFullyPaid = isFloorFullyPaid(
                                    docs, floorLabels[floor]!);
                                return Padding(
                                  padding:
                                  const EdgeInsets.only(right: 8.0),
                                  child: ChoiceChip(
                                    label:
                                    Text(floorLabels[floor]!),
                                    selected:
                                    selectedFloor == floor,
                                    onSelected: (_) => setState(
                                            () => selectedFloor = floor),
                                    selectedColor: isFullyPaid
                                        ? Colors.green.shade100
                                        : Colors.blue.shade100,
                                    labelStyle: TextStyle(
                                      color: selectedFloor == floor
                                          ? (isFullyPaid
                                          ? Colors.green.shade800
                                          : Colors.blue.shade900)
                                          : Colors.black87,
                                      fontWeight:
                                      FontWeight.w600,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),

                      // Units
                      CollapsibleSection(
                        title: 'Units',
                        icon: Icons.home_work_rounded,
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics:
                          const NeverScrollableScrollPhysics(),
                          itemCount: filteredDocs.length,
                          itemBuilder: (ctx2, i) {
                            final d = filteredDocs[i].data()
                            as Map<String, dynamic>;
                            final no =
                                d['flatNo']?.toString() ?? '—';
                            final tenant =
                                d['tenantName'] as String? ?? '';
                            final amt =
                            (d['amount'] ?? 0) as num;
                            final paidAmt =
                            (d['amountPaid'] ?? 0) as num;
                            final carryAmt =
                            (d['carryForward'] ?? 0) as num;
                            final dueAmt = amt + carryAmt;
                            final isPaid =
                                paidAmt >= dueAmt && dueAmt > 0;

                            final Color statusTint = isPaid
                                ? const Color(0xFFE8FFF3)
                                : (paidAmt > 0 || carryAmt > 0)
                                ? const Color(0xFFFFFAEB)
                                : const Color(0xFFFFF1F2);

                            final Color statusBorder = isPaid
                                ? const Color(0xFFDCFCE7)
                                : (paidAmt > 0 || carryAmt > 0)
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFFECACA);

                            return GestureDetector(
                              onLongPress: userRole == 'admin'
                                  ? () => _showEditPaymentDialog(
                                  context, filteredDocs[i])
                                  : null,
                              child: Card(
                                elevation: 0,
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(16),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: statusTint,
                                    borderRadius:
                                    BorderRadius.circular(16),
                                    border: Border.all(
                                        color: statusBorder),
                                  ),
                                  padding: const EdgeInsets.fromLTRB(
                                      14, 12, 14, 12),
                                  child: Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      // flat number
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                          BorderRadius.circular(
                                              12),
                                          border: Border.all(
                                              color: statusBorder),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.04),
                                              blurRadius: 10,
                                              offset:
                                              const Offset(0, 4),
                                            )
                                          ],
                                        ),
                                        alignment:
                                        Alignment.center,
                                        child: Text(
                                          no,
                                          style: const TextStyle(
                                              fontWeight:
                                              FontWeight.w900),
                                        ),
                                      ),
                                      const SizedBox(width: 12),

                                      // content
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    tenant.isEmpty
                                                        ? '—'
                                                        : tenant,
                                                    maxLines: 1,
                                                    overflow:
                                                    TextOverflow
                                                        .ellipsis,
                                                    style:
                                                    const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                      FontWeight
                                                          .w800,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                    width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      vertical: 4,
                                                      horizontal: 8),
                                                  decoration:
                                                  BoxDecoration(
                                                    color: isPaid
                                                        ? const Color(
                                                        0xFFDCFCE7)
                                                        : (paidAmt >
                                                        0 ||
                                                        carryAmt >
                                                            0)
                                                        ? const Color(
                                                        0xFFFEF3C7)
                                                        : const Color(
                                                        0xFFFEE2E2),
                                                    borderRadius:
                                                    BorderRadius
                                                        .circular(
                                                        8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                    MainAxisSize
                                                        .min,
                                                    children: [
                                                      Icon(
                                                        isPaid
                                                            ? Icons
                                                            .check_circle
                                                            : (paidAmt > 0 ||
                                                            carryAmt >
                                                                0)
                                                            ? Icons
                                                            .timelapse
                                                            : Icons
                                                            .warning_amber_rounded,
                                                        size: 14,
                                                        color: isPaid
                                                            ? const Color(
                                                            0xFF166534)
                                                            : (paidAmt > 0 || carryAmt > 0)
                                                            ? const Color(0xFF92400E)
                                                            : const Color(0xFF991B1B),
                                                      ),
                                                      const SizedBox(
                                                          width: 6),
                                                      Text(
                                                        isPaid
                                                            ? 'Paid'
                                                            : (paidAmt > 0 ||
                                                            carryAmt >
                                                                0)
                                                            ? 'Partial'
                                                            : 'Unpaid',
                                                        style:
                                                        TextStyle(
                                                          fontSize:
                                                          12,
                                                          fontWeight:
                                                          FontWeight
                                                              .w800,
                                                          color: isPaid
                                                              ? const Color(0xFF166534)
                                                              : (paidAmt > 0 || carryAmt > 0)
                                                              ? const Color(0xFF92400E)
                                                              : const Color(0xFF991B1B),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 14,
                                              runSpacing: 6,
                                              children: [
                                                _kv('Rent',
                                                    currency.format(amt)),
                                                if (carryAmt > 0)
                                                  _kv('Carry', currency
                                                      .format(carryAmt)),
                                                _kv('Paid', currency
                                                    .format(paidAmt)),
                                                if (!isPaid)
                                                  _kv(
                                                      'Remaining',
                                                      currency.format(
                                                          (amt +
                                                              carryAmt) -
                                                              paidAmt)),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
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

  // ---------- UI helpers ----------
  ChoiceChip _buildFilterChip(String label, RentFilter value) {
    final isSelected = filter == value;
    return ChoiceChip(
      label: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.0),
        child: Text(label),
      ),
      selected: isSelected,
      onSelected: (_) => setState(() => filter = value),
      backgroundColor: const Color(0xFFF3F4F6),
      selectedColor: const Color(0xFFE8EEFF),
      labelStyle: TextStyle(
        color: isSelected
            ? const Color(0xFF1F5EFF)
            : const Color(0xFF374151),
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected
              ? const Color(0xFFBDD3FF)
              : const Color(0xFFE5E7EB),
        ),
      ),
      elevation: 0,
      pressElevation: 0,
    );
  }

  Expanded _summaryCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEAEAEA)),
        ),
        padding:
        const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon,
                      size: 18, color: const Color(0xFF1F5EFF)),
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Container(
      padding:
      const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFEAEAEA)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$k: ',
              style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w700)),
          Text(v,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _DropdownShell extends StatelessWidget {
  final Widget child;
  const _DropdownShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAEAEA)),
      ),
      child: child,
    );
  }
}
