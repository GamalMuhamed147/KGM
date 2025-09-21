import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../components/summary_card.dart';
import '../widgets/warnings.dart';
import 'package:kgm_real_estate/screens/welcome_screen.dart';
import '../components/side_drawer.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/pdc_cheques_screen.dart';
import 'package:kgm_real_estate/screens/receipt_cheques/receipt_cheques_screen.dart';
import 'renewals_screen.dart';
import 'rent_collection_screen.dart';
import 'balance_summary.dart';
import 'paid_summary.dart';
import 'welcome_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../widgets/bottom_menu.dart';
import 'package:kgm_real_estate/screens/reports/report_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;

  int projectCount = 0, pdcCount = 0, receiptCount = 0, incomeTotal = 0;
  int chequesCount = 0, flatsToRenew = 0;
  double chequesTotal = 0;
  bool isLoading = true;
  String? username;
  double rentTotal = 0, rentPaid = 0, rentBalance = 0;
  String? userRole;
  List<String> userProjects = [];
  bool _showAmounts = false;
  DateTime? lastUpdated;
  int unreadMessages = 0;

  // Bottom menu index (0=Home dashboard)
  int _currentIndex = 0;

  // فورماتر للأرقام
  final NumberFormat _num = NumberFormat('#,###');

  @override
  void initState() {
    super.initState();
    fetchDashboardData();
    fetchUsername();
    fetchRentSummary();
    _fetchUnreadMessages();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(-0.2, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // === Messaging ===
  Future<void> _fetchUnreadMessages() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .where('email', isEqualTo: user.email)
        .limit(1)
        .get();

    final currentUsername = userDoc.docs.isNotEmpty
        ? userDoc.docs.first['username'] ?? user.email
        : user.email;

    final snapshot = await FirebaseFirestore.instance
        .collection('messages')
        .where('isRead', isEqualTo: false)
        .where('sender', isNotEqualTo: currentUsername)
        .get();

    if (!mounted) return;
    setState(() {
      unreadMessages = snapshot.docs.length;
    });
  }

  // === User ===
  Future<void> fetchUsername() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .where('email', isEqualTo: user.email)
            .limit(1)
            .get();

        if (!mounted) return;
        if (doc.docs.isNotEmpty) {
          final userData = doc.docs.first.data();
          setState(() {
            username = userData['username'];
            userRole = userData['role'];
            userProjects = List<String>.from(userData['projects'] ?? []);
          });
        }
      }
    } catch (e) {
      debugPrint('Username fetch error: $e');
    }
  }

  Future<void> _switchApp() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  // === Dashboard ===
  Future<void> fetchDashboardData() async {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();
    final currentMonthId = DateFormat('yyyy-MM').format(now);
    final nextMonth = DateTime(now.year, now.month + 1);

    try {
      final projectsSnap = await firestore.collection('projects').get();

      final pdcSnap = await firestore
          .collection('PDC_Cheques')
          .where('paid', isEqualTo: false)
          .get();

      final receiptSnap = await firestore
          .collection('Receipt_Cheques')
          .where('isPaid', isEqualTo: false)
          .get();

      final unpaidChequesSnap = await firestore
          .collection('PDC_Cheques')
          .where('paid', isEqualTo: false)
          .get();

      final flatsSnap = await firestore.collectionGroup('flats').get();

      int fRenew = 0;
      for (var doc in flatsSnap.docs) {
        try {
          final rawEndDate = doc['endDate'];
          if (rawEndDate is Timestamp) {
            final endDate = rawEndDate.toDate();
            if (endDate.year == nextMonth.year && endDate.month == nextMonth.month) {
              fRenew++;
            }
          }
        } catch (e) {
          debugPrint('flat endDate error: $e');
        }
      }

      int cCount = 0;
      double cTotal = 0.0;
      for (var doc in unpaidChequesSnap.docs) {
        try {
          final chequeDate = (doc['date'] as Timestamp).toDate();
          if (chequeDate.year == now.year && chequeDate.month == now.month) {
            cCount++;
            final amt = doc['amount'];
            if (amt is num) {
              cTotal += amt.toDouble();
            } else if (amt is String) {
              cTotal += double.tryParse(amt.replaceAll(',', '')) ?? 0.0;
            }
          }
        } catch (e) {
          debugPrint('cheque date error: $e');
        }
      }

      int totalIncome = 0;
      try {
        final incomeDoc =
        await firestore.collection('monthly_reports').doc(currentMonthId).get();
        if (incomeDoc.exists) {
          final data = incomeDoc.data()!;
          for (var value in data.values) {
            final map = value as Map<String, dynamic>?;
            if (map != null && map['totalIncome'] is int) {
              totalIncome += map['totalIncome'] as int;
            }
          }
        }
      } catch (e) {
        debugPrint('income report error: $e');
      }

      if (!mounted) return;
      setState(() {
        projectCount = projectsSnap.docs.length;
        pdcCount = pdcSnap.docs.length;
        receiptCount = receiptSnap.docs.length;
        incomeTotal = totalIncome;
        chequesCount = cCount;
        chequesTotal = cTotal;
        flatsToRenew = fRenew;
        isLoading = false;
        lastUpdated = DateTime.now();
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
    } catch (e) {
      debugPrint('Error loading dashboard data: $e');
      if (mounted) setState(() => isLoading = false);
    }
  }

  // === Rent Summary ===
  Future<void> fetchRentSummary() async {
    final now = DateTime.now();
    final monthColl = DateFormat('yyyy_MM').format(now);
    double total = 0, paid = 0, balance = 0;

    try {
      final projs = await FirebaseFirestore.instance.collection('Rent_Collection').get();
      for (var p in projs.docs) {
        final snap = await FirebaseFirestore.instance
            .collection('Rent_Collection')
            .doc(p.id)
            .collection(monthColl)
            .get();

        for (var d in snap.docs) {
          final m = (d['amount'] as num?) ?? 0;
          final c = (d['carryForward'] as num?) ?? 0;
          final pd = (d['amountPaid'] as num?) ?? 0;
          final due = m + c;
          total += due;
          paid += pd;
          balance += (due - pd);
        }
      }

      if (!mounted) return;
      setState(() {
        rentTotal = total;
        rentPaid = paid;
        rentBalance = balance;
      });
    } catch (e) {
      debugPrint('Rent summary fetch error: $e');
    }
  }

  // === UI Helpers ===
  Widget _lockedSummaryCard(String label) {
    return Expanded(
      child: Card(
        elevation: 0.5,
        color: Colors.grey.shade200,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: Column(
            children: [
              const Icon(Icons.lock, color: Colors.grey),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('—', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  String _welcomeText() {
    if (username == null) return '👋 Welcome';
    final honorific = (username == 'Joby') ? 'Ms.' : 'Mr.';
    return '👋 Welcome $honorific $username';
  }

  String? _percent(num part, num total, {bool withWord = false}) {
    if (total == 0) return null;
    final p = (part / total * 100).clamp(0, 100).toStringAsFixed(0);
    return withWord ? '$p% Collected' : '$p%';
  }

  // --- Dashboard Body (Home tab) ---
  Widget _buildDashboardBody(ColorScheme cs) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => isLoading = true);
        await Future.wait([
          fetchDashboardData(),
          fetchRentSummary(),
          _fetchUnreadMessages(),
        ]);
        if (mounted) {
          setState(() {
            isLoading = false;
            lastUpdated = DateTime.now();
          });
        }
      },
      child: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withOpacity(0.25),
                borderRadius: BorderRadius.circular(16),
              ),
              child: FadeTransition(
                opacity: _controller,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Text(
                    _welcomeText(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (userRole != 'collector')
              AlertsAccordion(
                chequesCount: chequesCount,
                chequesTotal: chequesTotal,
                flatsToRenew: flatsToRenew,
                monthName: DateFormat.MMMM().format(DateTime.now()),
              ),

            const SizedBox(height: 12),

            Text(
              '${DateFormat('MMMM yyyy').format(DateTime.now())} Summary',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),

            // Total Rent
            Row(
              children: [
                (username == 'Joby' || username == 'Khaled')
                    ? _lockedSummaryCard('Total Rent')
                    : Expanded(
                  child: SummaryCard(
                    icon: Icons.paid,
                    label: 'Total Rent',
                    value: _showAmounts
                        ? 'AED ${_num.format(rentTotal)}'
                        : 'AED •••••',
                    subtitle: _showAmounts
                        ? _percent(rentPaid, rentTotal, withWord: true)
                        : null,
                    backgroundColor: Colors.green.shade50,
                    iconColor: Colors.green,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Paid + Balance
            Row(
              children: [
                (username == 'Joby' || username == 'Khaled')
                    ? _lockedSummaryCard('Paid')
                    : Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const PaidSummaryScreen()),
                      );
                    },
                    child: SummaryCard(
                      icon: Icons.check_circle_outline,
                      label: 'Paid',
                      value: _showAmounts
                          ? 'AED ${_num.format(rentPaid)}'
                          : 'AED •••••',
                      subtitle: _showAmounts
                          ? _percent(rentPaid, rentTotal)
                          : null,
                      backgroundColor: Colors.teal.shade50,
                      iconColor: Colors.teal,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                (username == 'Joby' || username == 'Khaled')
                    ? _lockedSummaryCard('Balance')
                    : Expanded(
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                            const BalanceSummaryScreen()),
                      );
                    },
                    child: SummaryCard(
                      icon: Icons.account_balance_wallet,
                      label: 'Balance',
                      value: _showAmounts
                          ? 'AED ${_num.format(rentBalance)}'
                          : 'AED •••••',
                      subtitle: _showAmounts && rentTotal > 0
                          ? '${_percent(rentBalance, rentTotal)} Remaining'
                          : null,
                      backgroundColor: Colors.red.shade50,
                      iconColor: Colors.red,
                    ),
                  ),
                ),
              ],
            ),

            if (lastUpdated != null) ...[
              const SizedBox(height: 8),
              Text(
                '🔄 Last updated: ${DateFormat('d MMM, h:mm a').format(lastUpdated!)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final titles = [
      'KGM Real Estate',
      'Rent Collection',
      'PDC Cheques',
      'Receipt Cheques',
      'Renewals',
      'Reports',
    ];

    final pages = const [
      // index 0 handled by _buildDashboardBody
      RentCollectionScreen(),
      PdcChequesScreen(),
      ReceiptChequesScreen(),
      RenewalsScreen(),
      ProjectReportScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_currentIndex]),
        actions: [
          IconButton(
            tooltip: _showAmounts ? 'Hide amounts' : 'Show amounts',
            icon: Icon(_showAmounts ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _showAmounts = !_showAmounts),
          ),

          if (!kIsWeb)
            IconButton(
              tooltip: 'Switch App',
              icon: const Icon(Icons.swap_horiz_rounded),
              onPressed: _switchApp,
            ),

          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'switch') {
                await _switchApp();
              } else if (value == 'logout') {
                await FirebaseAuth.instance.signOut();
                if (!mounted) return;
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'switch',
                child: Text('Switch App'),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Logout'),
              ),
            ],
          ),
        ],
      ),

      drawer: userRole == 'collector' || username == null
          ? null
          : SideMenuDrawer(username: username!),

      body: IndexedStack(
        index: _currentIndex,
        children: [
          // Home Dashboard (نفس شاشتك كما هي بدون Quick Access)
          _buildDashboardBody(cs),

          // باقي الصفحات
          ...pages,
        ],
      ),

      bottomNavigationBar: KgmBottomMenu(
        currentIndex: _currentIndex,
        onChanged: (i) => setState(() => _currentIndex = i),
      ),

    );
  }
}
