import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/receipt_cheque.dart';
import 'receipt_cheque_row.dart';

class ReceiptGroupSection extends StatelessWidget {
  final String title;
  final List<ReceiptCheque> items;
  final bool isAdmin;
  final void Function(ReceiptCheque c, bool paid) onTogglePaid;
  final void Function(ReceiptCheque c) onDelete;

  const ReceiptGroupSection({
    super.key,
    required this.title,
    required this.items,
    required this.isAdmin,
    required this.onTogglePaid,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final total = items.fold<num>(0, (sum, c) => sum + c.amount);
    final fmt = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          margin: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                'Subtotal: ${fmt.format(total)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),

        const SizedBox(height: 6),

        // Rows
        ...items.map(
              (c) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ReceiptChequeRow(
              c: c,
              isAdmin: isAdmin,
              onTogglePaid: () => onTogglePaid(c, !c.isPaid),
              onDelete: () => onDelete(c),
            ),
          ),
        ),

        const SizedBox(height: 12),
      ],
    );
  }
}
