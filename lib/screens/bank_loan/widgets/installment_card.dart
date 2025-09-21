import 'package:flutter/material.dart';
import 'atoms.dart';


class InstallmentCard extends StatelessWidget {
  final int index;
  final String date;
  final bool paid;
  final String installmentText;
  final String principalText;
  final String profitText;


  const InstallmentCard({
    super.key,
    required this.index,
    required this.date,
    required this.paid,
    required this.installmentText,
    required this.principalText,
    required this.profitText,
  });


  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = paid ? cs.primaryContainer.withOpacity(.35) : cs.surfaceContainerHigh;


    return Card(
      elevation: 0,
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: paid ? cs.primary.withOpacity(0.35) : cs.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: paid ? cs.primary : cs.secondaryContainer,
              child: Icon(
                paid ? Icons.check_rounded : Icons.schedule_outlined,
                color: paid ? cs.onPrimary : cs.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 16,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  KV('No.', '#$index'),
                  KV('Date', date),
                  KV('Installment', installmentText),
                  KV('Principal', principalText),
                  KV('Profit', profitText),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}