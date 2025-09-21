import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/bank_loan.dart';
import '../models/installment.dart';


class BankLoanRepo {
  final FirebaseFirestore db;
  final String loanDocId; // e.g., 'kolkata_general'


  BankLoanRepo({required this.db, required this.loanDocId});


  DocumentReference get _loanDoc => db.collection('Bank_Loan').doc(loanDocId);
  CollectionReference get _installments => _loanDoc.collection('installments');


  Future<bool> isAdmin() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    final snap = await db.collection('users').doc(uid).get();
    final role = (snap.data()?['role'] ?? '').toString().toLowerCase();
    return role == 'admin' || role == 'administrator';
  }


  Future<BankLoan?> fetchLoan() async {
    final snap = await _loanDoc.get();
    if (!snap.exists) return null;
    return BankLoan.fromMap(snap.data() as Map<String, dynamic>);
  }


  Stream<List<Installment>> watchInstallments() {
    return _installments.orderBy('date').snapshots().map((qs) {
      final docs = qs.docs;
      return [
        for (var i = 0; i < docs.length; i++)
          Installment.fromMap(docs[i].data() as Map<String, dynamic>, i)
      ];
    });
  }
}