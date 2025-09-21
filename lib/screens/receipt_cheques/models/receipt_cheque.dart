// lib/screens/receipt_cheques/models/receipt_cheque.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ReceiptCheque {
  final String id;
  final String project;
  final String bank;
  final String chequeNo;
  final String? description;
  final num amount;
  final DateTime date;
  final bool isPaid;

  ReceiptCheque({
    required this.id,
    required this.project,
    required this.bank,
    required this.chequeNo,
    required this.amount,
    required this.date,
    required this.isPaid,
    this.description,
  });

  factory ReceiptCheque.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReceiptCheque(
      id: doc.id,
      project: (data['project'] ?? '').toString(),
      bank: (data['bank'] ?? '').toString(),
      chequeNo: (data['chequeNo'] ?? '').toString(),
      description: (data['description'] ?? '')?.toString(),
      amount: (data['amount'] ?? 0) as num,
      date: (data['date'] as Timestamp).toDate(),
      isPaid: data['isPaid'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
    'project': project,
    'bank': bank,
    'chequeNo': chequeNo,
    'description': description,
    'amount': amount,
    'date': Timestamp.fromDate(date),
    'isPaid': isPaid,
  };
}
