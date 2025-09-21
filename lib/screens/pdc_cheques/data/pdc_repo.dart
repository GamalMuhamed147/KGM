// lib/data/pdc_repo.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pdc_cheque.dart';

class PdcRepo {
  final _col = FirebaseFirestore.instance.collection('PDC_Cheques');

  Stream<List<PdcCheque>> streamAll() {
    return _col.orderBy('date').snapshots().map(
          (snap) => snap.docs.map(PdcCheque.fromDoc).toList(),
    );
  }

  Future<List<PdcCheque>> getOnce() async {
    final snap = await _col.get();
    return snap.docs.map(PdcCheque.fromDoc).toList();
  }

  Future<void> markPaid(String id, bool paid) {
    return _col.doc(id).update({'paid': paid});
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}
