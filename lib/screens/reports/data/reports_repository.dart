import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Totals {
  final num income;
  final num expenses;
  const Totals({required this.income, required this.expenses});
}

class ReportsRepository {
  final _db = FirebaseFirestore.instance;

  num _numOrZero(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v;
    if (v is String) return num.tryParse(v) ?? 0;
    return 0;
  }

  Future<bool> isAdmin() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    try {
      final snap = await _db.collection('users').doc(user.uid).get();
      final d = snap.data() ?? {};
      return d['role'] == 'admin' || d['userRole'] == 'admin' || d['isAdmin'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> fetchProjects() async {
    final snap = await _db.collection('Rent_Collection').get();
    final ids = snap.docs.map((d) => d.id).toList()..sort();
    return ids;
  }

  Future<List<String>> fetchMonths(String projectId) async {
    final doc = await _db.collection('Rent_Collection').doc(projectId).get();
    final data = (doc.data() ?? {});
    final arr = (data['months'] as List?)?.cast<String>() ?? <String>[];
    arr.sort((a, b) => b.compareTo(a)); // latest first
    return arr;
  }

  Future<Totals> calcTotals({required String project, required String month}) async {
    // income
    final rentSnap =
    await _db.collection('Rent_Collection').doc(project).collection(month).get();
    num income = 0;
    for (final d in rentSnap.docs) {
      final m = d.data();
      income += _numOrZero(m['amountPaid'] ?? m['paid'] ?? 0);
    }

    // expenses
    num expenses = 0;
    try {
      final expSnap =
      await _db.collection('Project_Expenses').doc(project).collection(month).get();
      for (final d in expSnap.docs) {
        expenses += _numOrZero(d.data()['amount']);
      }
    } catch (_) {}

    return Totals(income: income, expenses: expenses);
  }
}
