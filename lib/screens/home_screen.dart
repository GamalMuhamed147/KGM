import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/bank_loan_screen.dart';
import 'package:kgm_real_estate/screens/big_mart_screen.dart';
import 'package:kgm_real_estate/screens/hamdan_sultan_screen.dart';
import 'package:kgm_real_estate/screens/mbz_building_screen.dart';
import 'package:kgm_real_estate/screens/monthly_income_screen.dart';
import 'package:kgm_real_estate/screens/pdc_cheques_screen.dart';
import 'package:kgm_real_estate/screens/receipt_cheques_screen.dart';
import 'package:kgm_real_estate/screens/renewals_screen.dart';
import 'package:kgm_real_estate/screens/sharjah_bank_screen.dart';
import 'package:kgm_real_estate/screens/tourist_club_screen.dart';
import 'package:kgm_real_estate/screens/al_raha_screen.dart';
import 'package:kgm_real_estate/screens/villa_albateen_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int projectCount = 0;
  int pdcCount = 0;
  int receiptCount = 0;
  int incomeTotal = 0;
  bool isLoading = true;

  int chequesCount = 0;
  int chequesTotal = 0;
  int flatsToRenew = 0;

  @override
  void initState() {
    super.initState();
    fetchDashboardData();
  }

  Future<void> fetchDashboardData() async {
    try {
      final firestore = FirebaseFirestore.instance;

      final projectsSnap = await firestore.collection('projects').get();
      final totalProjects = projectsSnap.docs.length;

      final pdcSnap = await firestore.collection('PDC_Cheques').get();
      final totalPdc = pdcSnap.docs.length;

      final receiptSnap = await firestore.collection('Receipt_Cheques').get();
      final totalReceipts = receiptSnap.docs.length;

      final now = DateTime.now();
      final currentMonthId = DateFormat('yyyy-MM').format(now);
      final incomeDoc = await firestore.collection('monthly_reports').doc(currentMonthId).get();

      int totalIncome = 0;
      if (incomeDoc.exists) {
        final data = incomeDoc.data()!;
        for (var value in data.values) {
          final map = value as Map<String, dynamic>?;
          if (map != null && map['totalIncome'] is int) {
            totalIncome += map['totalIncome'] as int;
          }
        }
      }

      final thisMonth = DateTime(now.year, now.month);
      final nextMonth = DateTime(now.year, now.month + 1);

      final unpaidChequesSnap = await firestore
          .collection('PDC_Cheques')
          .where('isPaid', isEqualTo: false)
          .get();

      int cCount = 0;
      int cTotal = 0;
      for (var doc in unpaidChequesSnap.docs) {
        final chequeDate = (doc['date'] as Timestamp).toDate();
        if (chequeDate.year == thisMonth.year && chequeDate.month == thisMonth.month) {
          cCount++;
          if (doc['amount'] is int) cTotal += doc['amount'] as int;
        }
      }

      final flatsSnap = await firestore.collectionGroup('flats').get();
      int fRenew = 0;
      for (var doc in flatsSnap.docs) {
        try {
          final rawEndDate = doc['endDate'];
          if (rawEndDate != null && rawEndDate is Timestamp) {
            final endDate = rawEndDate.toDate();
            if (endDate.year == nextMonth.year && endDate.month == nextMonth.month) {
              fRenew++;
            }
          }
        } catch (e) {
          print('Error reading flat endDate: $e');
        }
      }

      setState(() {
        projectCount = totalProjects;
        pdcCount = totalPdc;
        receiptCount = totalReceipts;
        incomeTotal = totalIncome;
        chequesCount = cCount;
        chequesTotal = cTotal;
        flatsToRenew = fRenew;
        isLoading = false;
      });
    } catch (e, stack) {
      print('Error loading dashboard data: $e');
      print(stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KGM Real Estate')),
      drawer: const SideMenuDrawer(),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '👋 Welcome to KGM App',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            if (chequesCount > 0)
              Card(
                color: Colors.red[50],
                child: ListTile(
                  leading: const Icon(Icons.warning, color: Colors.red),
                  title: Text(
                    'You have $chequesCount cheques to pay in ${DateFormat.MMMM().format(DateTime.now())} totaling AED ${NumberFormat('#,###').format(chequesTotal)}',
                    style: TextStyle(color: Colors.red[900], fontWeight: FontWeight.bold),
                  ),
                ),
              ),

            if (flatsToRenew > 0)
              Card(
                color: Colors.blue[50],
                child: ListTile(
                  leading: const Icon(Icons.info, color: Colors.blue),
                  title: Text(
                    '$flatsToRenew contracts need renewal next month',
                    style: TextStyle(color: Colors.blue[900], fontWeight: FontWeight.bold),
                  ),
                ),
              ),

            const SizedBox(height: 16),
            Row(
              children: [
                _summaryCard(Icons.apartment, 'Projects', projectCount.toString()),
                const SizedBox(width: 12),
                _summaryCard(Icons.receipt, 'PDC Cheques', pdcCount.toString()),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _summaryCard(Icons.payment, 'Receipt Cheques', receiptCount.toString()),
                const SizedBox(width: 12),
                _summaryCard(Icons.attach_money, 'Income', 'AED ${NumberFormat('#,###').format(incomeTotal)}'),
              ],
            ),
            const SizedBox(height: 24),

            const Text('Quick Access', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _homeTile(context, Icons.receipt_long, 'PDC Cheques', const PdcChequesScreen()),
                _homeTile(context, Icons.payment, 'Receipt Cheques', const ReceiptChequesScreen()),
                _homeTile(context, Icons.pie_chart, 'Monthly Income', const MonthlyIncomeScreen()),
                _homeTile(context, Icons.update, 'Renewals', const RenewalsScreen()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(IconData icon, String label, String value) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, size: 30, color: Colors.teal),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _homeTile(BuildContext context, IconData icon, String label, Widget screen) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: Colors.indigo),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SideMenuDrawer extends StatelessWidget {
  const SideMenuDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.teal),
            child: Text('KGM Menu', style: TextStyle(color: Colors.white, fontSize: 24)),
          ),
          ListTile(
            leading: const Icon(Icons.pie_chart),
            title: const Text('Monthly Income'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyIncomeScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long),
            title: const Text('PDC Cheques'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PdcChequesScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.payment),
            title: const Text('Receipt Cheques'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReceiptChequesScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.update),
            title: const Text('Renewals'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RenewalsScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance),
            title: const Text('Bank Loan'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BankLoanScreen())),
          ),
          ExpansionTile(
            leading: const Icon(Icons.apartment),
            title: const Text('Projects'),
            children: [
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('Hamdan Sultan'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HamdanSultanScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('Big Mart'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BigMartScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('Tourist Club'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TouristClubScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('Sharjah Bank'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SharjahBankScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('MBZ Building'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MbzBuildingScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('Al Raha'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AlRahaScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.arrow_right),
                title: const Text('Villa Albateen'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VillaAlbateenScreen())),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
