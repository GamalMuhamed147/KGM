import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/reports/utils/formatters.dart';

class AddExpenseSheet extends StatefulWidget {
  final String projectId;
  final String monthId;

  const AddExpenseSheet({
    super.key,
    required this.projectId,
    required this.monthId,
  });

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();

  DateTime _date = DateTime.now();
  bool _saving = false;

  static const _categorySuggestions = <String>[
    'Rent Expenses',
    'Admin Fees',
    'Petty Cash',
    'Electricity',
    'Water',
    'Maintenance',
    'Cleaning',
    'Government Fees',
    'Fuel',
    'Transport',
    'Others',
  ];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _categoryCtrl.dispose();
    super.dispose();
  }

  num _numOrZero(String s) => num.tryParse(s) ?? 0;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('Project_Expenses')
          .doc(widget.projectId)
          .collection(widget.monthId)
          .add({
        'category': _categoryCtrl.text.trim(),
        'amount': _numOrZero(_amountCtrl.text.trim()),
        'note': _noteCtrl.text.trim(),
        'date': Timestamp.fromDate(_date),
        'createdBy': user?.displayName ?? user?.email ?? user?.uid ?? 'Unknown',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add expense: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('dd MMM yyyy');

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.receipt_long_rounded),
                  const SizedBox(width: 8),
                  Text(
                    'Add Expense • ${prettyProject(widget.projectId)} • ${widget.monthId}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _saving ? null : () => Navigator.pop(context, false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Divider(color: cs.outlineVariant),
              const SizedBox(height: 8),

              // Category (free text + autocomplete suggestions)
              Autocomplete<String>(
                optionsBuilder: (TextEditingValue te) {
                  final q = te.text.trim().toLowerCase();
                  if (q.isEmpty) return const Iterable<String>.empty();
                  return _categorySuggestions.where((c) => c.toLowerCase().contains(q));
                },
                fieldViewBuilder:
                    (context, controller, focusNode, onFieldSubmitted) {
                  _categoryCtrl.value = controller.value;
                  controller.addListener(() => _categoryCtrl.value = controller.value);
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a category' : null,
                    enabled: !_saving,
                  );
                },
                onSelected: (v) => _categoryCtrl.text = v,
              ),
              const SizedBox(height: 12),

              // Amount
              TextFormField(
                controller: _amountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Amount (AED)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = num.tryParse((v ?? '').trim());
                  if (n == null || n <= 0) return 'Enter a valid amount';
                  return null;
                },
                enabled: !_saving,
              ),
              const SizedBox(height: 12),

              // Note
              TextFormField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                maxLines: 2,
                enabled: !_saving,
              ),
              const SizedBox(height: 12),

              // Date
              Row(
                children: [
                  const Icon(Icons.event),
                  const SizedBox(width: 8),
                  Text(dateFmt.format(_date)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    icon: const Icon(Icons.edit_calendar),
                    label: const Text('Change'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Save
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_rounded),
                  label: Text(_saving ? 'Saving...' : 'Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
