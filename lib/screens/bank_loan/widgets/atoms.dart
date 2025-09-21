import 'package:flutter/material.dart';

class InfoPill extends StatelessWidget {
  final String label;
  final String value;
  const InfoPill({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(
          '$label: ',
          style: TextStyle(
            color: cs.onSecondaryContainer.withOpacity(0.85),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(value, style: TextStyle(color: cs.onSecondaryContainer)),
      ]),
    );
  }
}

class KV extends StatelessWidget {
  final String k;
  final String v;
  const KV(this.k, this.v, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(
        '$k: ',
        style: TextStyle(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      Text(v),
    ]);
  }
}

class KeyValue extends StatelessWidget {
  final String label;
  final String value;
  const KeyValue({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(
        '$label: ',
        style: TextStyle(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
      Text(value),
    ]);
  }
}

class AccessDenied extends StatelessWidget {
  const AccessDenied({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Card(
        elevation: 0,
        color: cs.errorContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cs.error.withOpacity(0.25)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.lock_outline, color: cs.onErrorContainer),
            const SizedBox(height: 12),
            Text(
              'Access restricted',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: cs.onErrorContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'This page is for admins only.',
              style: TextStyle(color: cs.onErrorContainer),
            ),
          ]),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String message;
  const EmptyState({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.info_outline, color: cs.onSurfaceVariant),
        const SizedBox(height: 8),
        Text(message, style: TextStyle(color: cs.onSurfaceVariant)),
      ]),
    );
  }
}
