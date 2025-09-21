// models/flat.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Flat {
  final String id;
  final String tenantName;
  final String flatNo;
  final DateTime? startDate;
  final DateTime? endDate;
  final num amount;
  // ضفنا هنا:
  final String? number;
  final num securityDeposit;
  final String contractUrl;
  final String chequesUrl;

  Flat({
    required this.id,
    required this.tenantName,
    required this.flatNo,
    required this.startDate,
    required this.endDate,
    required this.amount,
    this.number,
    required this.securityDeposit,
    required this.contractUrl,
    required this.chequesUrl,
  });

  factory Flat.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Flat(
      id: doc.id,
      tenantName: d['tenantName'] ?? '',
      flatNo: d['flatNo'] ?? '',
      startDate: d['startDate'] != null ? (d['startDate'] as Timestamp).toDate() : null,
      endDate:   d['endDate']   != null ? (d['endDate']   as Timestamp).toDate() : null,
      amount: (d['amount'] ?? 0) as num,
      // قراءة رقم الهاتف من الحقل number في الدوكيومنت:
      number: d['number'] as String?,
      securityDeposit: (d['securityDeposit'] ?? 0) as num,
      contractUrl: d['contractUrl'] ?? '',
      chequesUrl:  d['chequesUrl']  ?? '',
    );
  }
}
