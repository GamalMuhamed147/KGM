import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/models/pdc_cheque.dart';

class PdcChequeRow extends StatelessWidget {
  final PdcCheque c;
  final VoidCallback? onTogglePaid;
  final VoidCallback? onDelete;
  final bool isAdmin;

  const PdcChequeRow({
    super.key,
    required this.c,
    this.onTogglePaid,
    this.onDelete,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
    final overdue = !c.paid && c.date.isBefore(DateTime.now());
    final cs = Theme.of(context).colorScheme;
    final isSmall = MediaQuery.of(context).size.width < 700;

    if (isSmall) {
      // 📱 موبايل: كارت مبسط
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          onTap: () => _showActions(context),
          title: Text(
            c.description?.isNotEmpty == true ? c.description! : '(No Description)',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('📅 ${DateFormat('MMM d, yyyy').format(c.date)}'),
                Text('🏦 Bank: ${c.bank}'),
                Text('🏢 Project: ${c.project}'),
                Text('🧾 Cheque No: #${c.chequeNo}'),
              ],
            ),
          ),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmt.format(c.amount),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.paid
                      ? Colors.green.withOpacity(.12)
                      : overdue
                      ? Colors.red.withOpacity(.12)
                      : Colors.orange.withOpacity(.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  c.paid ? 'Paid' : (overdue ? 'Overdue' : 'Unpaid'),
                  style: TextStyle(
                    fontSize: 12,
                    color: c.paid ? Colors.green[700] : (overdue ? Colors.red[700] : Colors.orange[700]),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // 💻 شاشة عريضة: نفس الشكل الحالي
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _showActions(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 120,
                  child: Text(DateFormat('MMM d, yyyy').format(c.date),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                SizedBox(width: 110, child: Text('#${c.chequeNo}', overflow: TextOverflow.ellipsis)),
                Expanded(
                  child: Text(c.description?.isNotEmpty == true ? c.description! : '-',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                SizedBox(width: 110, child: Text(c.bank, maxLines: 1, overflow: TextOverflow.ellipsis)),
                SizedBox(width: 140, child: Text(c.project, maxLines: 1, overflow: TextOverflow.ellipsis)),
                SizedBox(
                  width: 140,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(fmt.format(c.amount), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.paid
                        ? Colors.green.withOpacity(.12)
                        : overdue
                        ? Colors.red.withOpacity(.12)
                        : Colors.orange.withOpacity(.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    c.paid ? 'Paid' : (overdue ? 'Overdue' : 'Unpaid'),
                    style: TextStyle(
                      fontSize: 12,
                      color: c.paid ? Colors.green[700] : (overdue ? Colors.red[700] : Colors.orange[700]),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  void _showActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(c.paid ? Icons.undo_rounded : Icons.check_circle_rounded),
              title: Text(c.paid ? 'Mark as Unpaid' : 'Mark as Paid'),
              onTap: () {
                Navigator.pop(context);
                onTogglePaid?.call();
              },
            ),
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.delete_forever_rounded, color: Colors.red),
                title: const Text('Delete', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  onDelete?.call();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
