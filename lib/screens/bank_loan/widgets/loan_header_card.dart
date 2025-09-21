import 'package:flutter/material.dart';
import 'atoms.dart';


class LoanHeaderCard extends StatelessWidget {
  final String title;
  final String financeNumber;
  final String maturity;
  final String paymentFrequency;


  const LoanHeaderCard({
    super.key,
    required this.title,
    required this.financeNumber,
    required this.maturity,
    required this.paymentFrequency,
  });


  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 18,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: cs.primaryContainer,
              child:
              Icon(Icons.account_balance_outlined, color: cs.onPrimaryContainer),
            ),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            InfoPill(label: 'Agreement', value: financeNumber),
            InfoPill(label: 'Maturity', value: maturity),
            InfoPill(label: 'Frequency', value: paymentFrequency),
          ],
        ),
      ),
    );
  }
}