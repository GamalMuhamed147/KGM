// lib/screens/receipt_cheques/utils/receipt_filters.dart
import 'package:intl/intl.dart';
import '../../pdc_cheques/utils/pdc_filters.dart' show ChequeView; // نعيد استعمال الـ enum
import '../models/receipt_cheque.dart';

class ReceiptFilters {
  String? project;
  String? bank;
  String? status = 'unpaid'; // default
  DateTime? from;
  DateTime? to;
  String search = '';

  bool matches(ReceiptCheque c) {
    final byProject = project == null || c.project == project;
    final byBank = bank == null || c.bank == bank;
    final byFrom = from == null || !c.date.isBefore(from!);
    final byTo = to == null || !c.date.isAfter(to!);
    final bySearch = search.isEmpty || c.chequeNo.contains(search) || (c.description ?? '').contains(search);
    final byStatus =
        status == null || (status == 'paid' && c.isPaid) || (status == 'unpaid' && !c.isPaid);
    return byProject && byBank && byFrom && byTo && bySearch && byStatus;
  }

  String groupKey(ReceiptCheque c, ChequeView view) {
    switch (view) {
      case ChequeView.byProject:
        return c.project;
      case ChequeView.byBank:
        return c.bank;
      case ChequeView.byMonth:
        return DateFormat('MMMM yyyy').format(c.date);
      case ChequeView.list:
      default:
        return '';
    }
  }

  Map<String, List<ReceiptCheque>> group(List<ReceiptCheque> items, ChequeView view) {
    final Map<String, List<ReceiptCheque>> m = {};
    for (final c in items) {
      final k = groupKey(c, view);
      if (k.isEmpty) continue;
      m.putIfAbsent(k, () => []).add(c);
    }
    return m;
  }
}
