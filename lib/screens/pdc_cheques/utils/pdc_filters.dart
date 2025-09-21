// lib/utils/pdc_filters.dart
import 'package:intl/intl.dart';
import '../models/pdc_cheque.dart';

enum ChequeView { list, byProject, byBank, byMonth }

class PdcFilters {
  String? project;
  String? bank;
  String? status = 'unpaid'; // 'paid' | 'unpaid' | null
  DateTime? from;
  DateTime? to;
  String search = '';

  bool matches(PdcCheque c) {
    final byProject = project == null || c.project == project;
    final byBank = bank == null || c.bank == bank;
    final byFrom = from == null || !c.date.isBefore(from!);
    final byTo = to == null || !c.date.isAfter(to!);
    final bySearch = search.isEmpty || c.chequeNo.contains(search) || (c.description ?? '').contains(search);
    final byStatus =
        status == null || (status == 'paid' && c.paid) || (status == 'unpaid' && !c.paid);
    return byProject && byBank && byFrom && byTo && bySearch && byStatus;
  }

  String groupKey(PdcCheque c, ChequeView view) {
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

  Map<String, List<PdcCheque>> group(List<PdcCheque> items, ChequeView view) {
    final Map<String, List<PdcCheque>> m = {};
    for (final c in items) {
      final k = groupKey(c, view);
      if (k.isEmpty) continue;
      m.putIfAbsent(k, () => []).add(c);
    }
    return m;
  }
}
