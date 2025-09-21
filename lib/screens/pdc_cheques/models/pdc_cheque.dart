// lib/models/pdc_cheque.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class PdcCheque {
  final String id;
  final String project;
  final String bank;
  final String chequeNo;
  final String? description;
  final num amount;
  final DateTime date;
  final bool paid;

  PdcCheque({
    required this.id,
    required this.project,
    required this.bank,
    required this.chequeNo,
    required this.amount,
    required this.date,
    required this.paid,
    this.description,
  });

  factory PdcCheque.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PdcCheque(
      id: doc.id,
      project: (data['project'] ?? '').toString(),
      bank: (data['bank'] ?? '').toString(),
      chequeNo: (data['chequeNo'] ?? '').toString(),
      description: (data['description'] ?? '')?.toString(),
      amount: (data['amount'] ?? 0) as num,
      date: (data['date'] as Timestamp).toDate(),
      paid: data['paid'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
    'project': project,
    'bank': bank,
    'chequeNo': chequeNo,
    'description': description,
    'amount': amount,
    'date': Timestamp.fromDate(date),
    'paid': paid,
  };
}
