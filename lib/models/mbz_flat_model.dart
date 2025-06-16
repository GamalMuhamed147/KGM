import 'package:cloud_firestore/cloud_firestore.dart';

class MbzFlat {
  final String flatNo;
  final String tenantName;
  final DateTime startDate;
  final DateTime endDate;
  final num amount;
  final num securityDeposit;
  final num managementFees;
  final num vatAmount;
  final int numberOfPayments;

  MbzFlat({
    required this.flatNo,
    required this.tenantName,
    required this.startDate,
    required this.endDate,
    required this.amount,
    required this.securityDeposit,
    required this.managementFees,
    required this.vatAmount,
    required this.numberOfPayments,
  });

  factory MbzFlat.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MbzFlat(
      flatNo: data['flatNo'] ?? '',
      tenantName: data['tenantName'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      amount: data['amount'] ?? 0,
      securityDeposit: data['securityDeposit'] ?? 0,
      managementFees: data['managementFees'] ?? 0,
      vatAmount: data['vatAmount'] ?? 0,
      numberOfPayments: data['numberOfPayments'] ?? 1,
    );
  }
}
