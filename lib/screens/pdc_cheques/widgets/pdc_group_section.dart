import 'package:flutter/material.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/models/pdc_cheque.dart';
import 'pdc_cheque_row.dart';

class PdcGroupSection extends StatelessWidget {
  final String title;
  final List<PdcCheque> items;
  final bool isAdmin;
  final void Function(PdcCheque c, bool paid) onTogglePaid;
  final void Function(PdcCheque c) onDelete;

  const PdcGroupSection({
    super.key,
    required this.title,
    required this.items,
    required this.isAdmin,
    required this.onTogglePaid,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final total = items.fold<num>(0, (s, c) => s + c.amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
              Text('Subtotal: $total', style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ...items.map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: PdcChequeRow(
            c: c,
            isAdmin: isAdmin,
            onTogglePaid: () => onTogglePaid(c, !c.paid),
            onDelete: () => onDelete(c),
          ),
        )),
        const SizedBox(height: 10),
      ],
    );
  }
}
