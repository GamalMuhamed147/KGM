import 'package:flutter/material.dart';
import 'package:kgm_real_estate/screens/reports/utils/formatters.dart';


class ChartsPlaceholder extends StatelessWidget {
  final bool hasSelection;
  final String? project;
  final String? month;

  const ChartsPlaceholder({
    super.key,
    required this.hasSelection,
    required this.project,
    required this.month,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            hasSelection
                ? 'Ready for charts • ${project != null ? prettyProject(project!) : ""} • ${month ?? ""}'
                : 'Select a project and month to see the report',

            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
