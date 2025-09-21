import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/receipt_filters.dart';

class ReceiptFiltersBar extends StatelessWidget {
  final ReceiptFilters filters;
  final List<String> projectOptions;
  final List<String> bankOptions;
  final void Function(void Function()) setStateWrapper;

  const ReceiptFiltersBar({
    super.key,
    required this.filters,
    required this.projectOptions,
    required this.bankOptions,
    required this.setStateWrapper,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.of(context).size.width;
    final isSmall = width < 600;

    final dd = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: cs.surfaceContainerHighest.withOpacity(.5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Search
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isSmall ? double.infinity : 220),
              child: TextField(
                decoration: dd.copyWith(prefixIcon: const Icon(Icons.search), hintText: 'Search cheque/desc'),
                onChanged: (v) => setStateWrapper(() => filters.search = v.trim()),
              ),
            ),

            // Project
            _DropdownChip(
              label: 'Project',
              value: filters.project,
              items: projectOptions,
              onChanged: (v) => setStateWrapper(() => filters.project = v),
            ),

            // Bank
            _DropdownChip(
              label: 'Bank',
              value: filters.bank,
              items: bankOptions,
              onChanged: (v) => setStateWrapper(() => filters.bank = v),
            ),

            // Status
            _DropdownChip(
              label: 'Status',
              value: filters.status,
              items: const ['paid', 'unpaid'],
              onChanged: (v) => setStateWrapper(() => filters.status = v),
            ),

            // From Date
            _DateChip(
              label: 'From',
              date: filters.from,
              onPicked: (d) => setStateWrapper(() => filters.from = d),
            ),

            // To Date
            _DateChip(
              label: 'To',
              date: filters.to,
              onPicked: (d) => setStateWrapper(() => filters.to = d),
            ),

            // Reset Button
            TextButton.icon(
              onPressed: () => setStateWrapper(() {
                filters
                  ..project = null
                  ..bank = null
                  ..status = 'unpaid'
                  ..from = null
                  ..to = null
                  ..search = '';
              }),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reset'),
            ),
          ],
        ),
      ],
    );
  }
}

class _DropdownChip extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DropdownChip({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<String>(
        value: value,
        hint: Text(label),
        items: [
          const DropdownMenuItem<String>(value: null, child: Text('All')),
          ...items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        ],
        onChanged: onChanged,
        underline: const SizedBox.shrink(),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final String label;
  final DateTime? date;
  final ValueChanged<DateTime?> onPicked;

  const _DateChip({
    required this.label,
    required this.date,
    required this.onPicked,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          firstDate: DateTime(now.year - 5),
          lastDate: DateTime(now.year + 5),
          initialDate: date ?? now,
        );
        if (picked != null) onPicked(picked);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(date == null ? label : DateFormat.yMMMd().format(date!)),
      ),
    );
  }
}
