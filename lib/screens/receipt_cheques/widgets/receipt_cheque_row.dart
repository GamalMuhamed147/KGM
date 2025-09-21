// lib/screens/receipt_cheques/widgets/receipt_cheque_row.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/receipt_cheque.dart';

class ReceiptChequeRow extends StatelessWidget {
  final ReceiptCheque c;
  final VoidCallback? onTogglePaid;
  final VoidCallback? onDelete;
  final bool isAdmin;

  const ReceiptChequeRow({
    super.key,
    required this.c,
    this.onTogglePaid,
    this.onDelete,
    this.isAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
    final overdue = !c.isPaid && c.date.isBefore(DateTime.now());
    final cs = Theme.of(context).colorScheme;

    final isWideScreen = MediaQuery.of(context).size.width > 600;

    if (isWideScreen) {
      // 👨‍💻 Web/Desktop view (table-style row)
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
                    color: c.isPaid
                        ? Colors.green.withOpacity(.12)
                        : overdue
                        ? Colors.red.withOpacity(.12)
                        : Colors.orange.withOpacity(.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    c.isPaid ? 'Paid' : (overdue ? 'Overdue' : 'Unpaid'),
                    style: TextStyle(
                      fontSize: 12,
                      color: c.isPaid ? Colors.green[700] : (overdue ? Colors.red[700] : Colors.orange[700]),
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

    // 📱 Mobile (card-style like PDC)
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showActions(context),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 2),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.description ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(DateFormat.yMMMd().format(c.date)),
                  const Spacer(),
                  Text(fmt.format(c.amount),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.account_balance, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(child: Text(c.bank, overflow: TextOverflow.ellipsis)),
              ]),
              Row(children: [
                const Icon(Icons.location_city, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(child: Text(c.project, overflow: TextOverflow.ellipsis)),
              ]),
              Row(children: [
                const Icon(Icons.description, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(child: Text('Cheque No: #${c.chequeNo}', overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: c.isPaid
                        ? Colors.green.withOpacity(.15)
                        : overdue
                        ? Colors.red.withOpacity(.15)
                        : Colors.orange.withOpacity(.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    c.isPaid ? 'Paid' : (overdue ? 'Overdue' : 'Unpaid'),
                    style: TextStyle(
                      color: c.isPaid
                          ? Colors.green[700]
                          : overdue
                          ? Colors.red[700]
                          : Colors.orange[700],
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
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
              leading: Icon(c.isPaid ? Icons.undo_rounded : Icons.check_circle_rounded),
              title: Text(c.isPaid ? 'Mark as Unpaid' : 'Mark as Paid'),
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
