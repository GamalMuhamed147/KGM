import 'package:flutter/material.dart';
import 'income_expense_bar_chart.dart';
import 'expenses_pie_chart.dart';
import 'charts_placeholder.dart';

class ChartsArea extends StatelessWidget {
  final bool hasSelection;
  final String? project;
  final String? month;
  final num income;
  final num expenses;

  const ChartsArea({
    super.key,
    required this.hasSelection,
    required this.project,
    required this.month,
    required this.income,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasSelection || project == null || month == null) {
      return ChartsPlaceholder(
        hasSelection: hasSelection,
        project: project,
        month: month,
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final isWide = c.maxWidth >= 900;
        final children = [
          Expanded(child: IncomeExpenseBarChart(income: income, expenses: expenses)),
          const SizedBox(width: 12, height: 12),
          Expanded(child: ExpensesPieChart(projectId: project!, monthId: month!)),
        ];

        return isWide
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
      },
    );
  }
}
