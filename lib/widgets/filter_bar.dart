import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class FilterBar extends StatelessWidget {
  final TextEditingController searchController;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String? selectedProject;
  final String? selectedBank;
  final String? paymentStatus;

  final List<String> projectOptions;
  final List<String>? bankOptions;

  final Function(String) onSearchChanged;
  final Function(String?) onProjectChanged;
  final Function(String?) onStatusChanged;
  final Function()? onReset;
  final Function(DateTime) onFromDatePicked;
  final Function(DateTime) onToDatePicked;
  final Function(String?)? onBankChanged;

  const FilterBar({
    super.key,
    required this.searchController,
    required this.fromDate,
    required this.toDate,
    required this.selectedProject,
    required this.paymentStatus,
    required this.projectOptions,
    this.selectedBank,
    this.bankOptions,
    required this.onSearchChanged,
    required this.onProjectChanged,
    required this.onStatusChanged,
    this.onBankChanged,
    required this.onReset,
    required this.onFromDatePicked,
    required this.onToDatePicked,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: searchController,
          decoration: const InputDecoration(
            labelText: 'Search by Cheque No',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.numberWithOptions(decimal: false),
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: onSearchChanged,
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: 'Filter by Project'),
          value: selectedProject,
          isExpanded: true,
          items: [
            const DropdownMenuItem(value: null, child: Text("All Projects")),
            ...projectOptions.map((proj) => DropdownMenuItem(value: proj, child: Text(proj))),
          ],
          onChanged: onProjectChanged,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            if (bankOptions != null && onBankChanged != null)
              Expanded(
                child: DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Filter by Bank'),
                  value: selectedBank,
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(value: null, child: Text("All Banks")),
                    ...bankOptions!.map((bank) => DropdownMenuItem(value: bank, child: Text(bank))),
                  ],
                  onChanged: onBankChanged,
                ),
              ),
            if (bankOptions != null) const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Filter by Status'),
                value: paymentStatus,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'unpaid', child: Text("Unpaid")),
                  DropdownMenuItem(value: 'paid', child: Text("Paid")),
                  DropdownMenuItem(value: null, child: Text("All")),
                ],
                onChanged: onStatusChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text(fromDate == null ? 'From Date' : DateFormat.yMMMd().format(fromDate!)),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: fromDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) onFromDatePicked(picked);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton.icon(
                icon: const Icon(Icons.date_range),
                label: Text(toDate == null ? 'To Date' : DateFormat.yMMMd().format(toDate!)),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: toDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) onToDatePicked(picked);
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onReset,
              tooltip: 'Reset Filters',
              icon: const Icon(Icons.refresh, color: Colors.redAccent),
            ),
          ],
        ),
      ],
    );
  }
}