import 'package:intl/intl.dart';


class Fmt {
  static final currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 2);
  static final num = NumberFormat('#,##0.00');
  static final date = DateFormat('d MMM yyyy');
}