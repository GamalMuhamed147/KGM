import 'package:flutter/material.dart';

class ProgressCard extends StatelessWidget {
  final double progress;
  final String paidText;
  final String disbursed;
  final String initialFees;
  final String frequency;
  final String tenor;

  const ProgressCard({
    super.key,
    required this.progress,
    required this.paidText,
    required this.disbursed,
    required this.initialFees,
    required this.frequency,
    required this.tenor,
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            children: [
              const Icon(Icons.trending_up, size: 20),
              const SizedBox(width: 8),
              Text(
                'Repayment Progress',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(progress * 100).toStringAsFixed(1)}%',
                  style: TextStyle(color: cs.onPrimaryContainer),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: progress, minHeight: 10),
          ),
          const SizedBox(height: 10),
          // ملحوظة: صفوف التفاصيل (KeyValue) بنضيفها في الشاشة تحت الكارت مباشرة
        ]),
      ),
    );
  }
}
