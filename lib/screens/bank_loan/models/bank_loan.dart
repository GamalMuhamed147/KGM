import 'package:cloud_firestore/cloud_firestore.dart';


class BankLoan {
  final String productName;
  final String financeNumber;
  final Timestamp? maturityDate;
  final String paymentFrequency;
  final int tenorMonths;
  final double disbursedAmount;
  final double initialFees;


  const BankLoan({
    required this.productName,
    required this.financeNumber,
    required this.maturityDate,
    required this.paymentFrequency,
    required this.tenorMonths,
    required this.disbursedAmount,
    required this.initialFees,
  });


  factory BankLoan.fromMap(Map<String, dynamic> m) => BankLoan(
    productName: (m['productName'] ?? '—').toString(),
    financeNumber: (m['financeNumber'] ?? '—').toString(),
    maturityDate: m['maturityDate'] as Timestamp?,
    paymentFrequency: (m['paymentFrequency'] ?? '—').toString(),
    tenorMonths: (m['tenorMonths'] ?? 0) is int
        ? m['tenorMonths'] as int
        : int.tryParse((m['tenorMonths'] ?? '0').toString()) ?? 0,
    disbursedAmount: ((m['disbursedAmount'] ?? 0) as num).toDouble(),
    initialFees: ((m['initialFees'] ?? 0) as num).toDouble(),
  );
}