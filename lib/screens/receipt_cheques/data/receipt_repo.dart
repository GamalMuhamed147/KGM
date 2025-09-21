// lib/screens/receipt_cheques/data/receipt_repo.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/receipt_cheque.dart';

class ReceiptRepo {
  final _col = FirebaseFirestore.instance.collection('Receipt_Cheques');

  Stream<List<ReceiptCheque>> streamAll() {
    return _col.orderBy('date').snapshots().map(
          (snap) => snap.docs.map(ReceiptCheque.fromDoc).toList(),
    );
  }

  Future<List<ReceiptCheque>> getOnce() async {
    final snap = await _col.get();
    return snap.docs.map(ReceiptCheque.fromDoc).toList();
  }

  Future<void> markPaid(String id, bool paid) {
    return _col.doc(id).update({'isPaid': paid});
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}
