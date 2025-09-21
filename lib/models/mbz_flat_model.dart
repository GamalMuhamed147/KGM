import 'package:cloud_firestore/cloud_firestore.dart';

class MbzFlat {
  final String flatNo;
  final String tenantName;
  final DateTime startDate;
  final DateTime endDate;
  final double amount;
  final double securityDeposit;
  final double managementFees;
  final double vatAmount;
  final int numberOfPayments;
  final String? contractUrl;
  final String? chequesUrl;
  final double bankFees;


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
    this.contractUrl,
    this.chequesUrl,
    required this.bankFees,

  });

  factory MbzFlat.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MbzFlat(
      flatNo: data['flatNo'] ?? '',
      tenantName: data['tenantName'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      amount: (data['amount'] ?? 0).toDouble(),
      securityDeposit: (data['securityDeposit'] ?? 0).toDouble(),
      managementFees: (data['managementFees'] ?? 0).toDouble(),
      vatAmount: (data['vatAmount'] ?? 0).toDouble(),
      numberOfPayments: (data['numberOfPayments'] ?? 1).toInt(),
      contractUrl: data['contractUrl'], // nullable
      chequesUrl: data['chequesUrl'],   // nullable
      bankFees: (data['bankFees'] ?? 0).toDouble(),

    );
  }
}
