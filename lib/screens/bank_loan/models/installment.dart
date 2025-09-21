import 'package:cloud_firestore/cloud_firestore.dart';


class Installment {
  final int index; // optional sequence number (fallback to order)
  final Timestamp? date;
  final double principal;
  final double profit;
  final double installment;
  final bool paid;


  const Installment({
    required this.index,
    required this.date,
    required this.principal,
    required this.profit,
    required this.installment,
    required this.paid,
  });


  factory Installment.fromMap(Map<String, dynamic> m, int i) => Installment(
    index: (m['index'] ?? i + 1) is int ? m['index'] ?? (i + 1) : i + 1,
    date: m['date'] as Timestamp?,
    principal: ((m['principal'] ?? 0) as num).toDouble(),
    profit: ((m['profit'] ?? 0) as num).toDouble(),
    installment: ((m['installment'] ?? 0) as num).toDouble(),
    paid: (m['paid'] ?? false) == true,
  );
}