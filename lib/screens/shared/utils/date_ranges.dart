// lib/screens/pdc_cheques/utils/date_ranges.dart
class MonthRange {
  final DateTime start;
  final DateTime end; // نهاية اليوم الأخير
  const MonthRange(this.start, this.end);
}

DateTime _monthStart(DateTime d) => DateTime(d.year, d.month, 1);
DateTime _monthEnd(DateTime d) {
  final start = _monthStart(d);
  final next = DateTime(start.year, start.month + 1, 1);
  return next.subtract(const Duration(milliseconds: 1)); // نهاية آخر يوم
}

MonthRange currentMonthRange([DateTime? now]) {
  final n = now ?? DateTime.now();
  final s = _monthStart(n);
  final e = _monthEnd(n);
  return MonthRange(s, e);
}

MonthRange nextMonthRange([DateTime? now]) {
  final n = now ?? DateTime.now();
  final s = _monthStart(DateTime(n.year, n.month + 1, 1));
  final e = _monthEnd(s);
  return MonthRange(s, e);
}
