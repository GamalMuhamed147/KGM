// file: lib/screens/reports/project_report_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/reports/utils/formatters.dart';
import 'data/reports_repository.dart';
import 'sheets/add_expense_sheet.dart';
import 'sheets/expenses_list_sheet.dart';
import 'widgets/total_card.dart';
import 'widgets/skeletons.dart';
import 'widgets/charts_placeholder.dart';
import 'sheets/income_list_sheet.dart';
import 'widgets/charts_area.dart';

class ProjectReportScreen extends StatefulWidget {
  const ProjectReportScreen({super.key});

  @override
  State<ProjectReportScreen> createState() => _ProjectReportScreenState();
}

class _ProjectReportScreenState extends State<ProjectReportScreen> {
  // UI state
  String? _selectedProject;
  String? _selectedMonth; // بصيغة yyyy_MM (مثال: 2025_09)
  bool _loadingProjects = true;
  bool _loadingMonths = false;
  bool _loadingTotals = false;
  String? _error;

  // Admin
  bool _isAdmin = false;
  bool _checkingAdmin = true;

  // Data
  final List<String> _projects = [];
  final List<String> _months = [];
  num _totalIncome = 0;
  num _totalExpenses = 0;

  final _repo = ReportsRepository();

  // ===== Helpers for month gating =====

  /// تحويل "yyyy_MM" إلى DateTime لأول يوم في الشهر
  DateTime _parseMonthId(String m) {
    final p = m.split('_');
    return DateTime(int.parse(p[0]), int.parse(p[1]), 1);
  }

  /// أول يوم في الشهر التالي (محليًا)
  DateTime _firstDayOfNextMonth(DateTime month) => DateTime(month.year, month.month + 1, 1);

  /// هل monthId هو الشهر الحالي (حسب ساعة الجهاز)
  bool _isCurrentMonthId(String m) {
    final now = DateTime.now();
    final current = '${now.year}_${now.month.toString().padLeft(2, '0')}';
    return m == current;
  }

  /// يظهر التقرير للجميع بدءًا من أول يوم في الشهر التالي (شامل)
  bool _isReleasedForEveryone(String m) {
    final now = DateTime.now();
    final releaseAt = _firstDayOfNextMonth(_parseMonthId(m));
    return !now.isBefore(releaseAt); // now >= releaseAt
  }

  String _formatReleaseDate(String m) {
    final releaseAt = _firstDayOfNextMonth(_parseMonthId(m));
    return DateFormat('d/M/yyyy').format(releaseAt); // مثال: 1/10/2025
  }

  String _prettyMonth(String m) {
    try {
      final p = m.split('_');
      final dt = DateTime(int.parse(p[0]), int.parse(p[1]), 1);
      return DateFormat('MMMM yyyy').format(dt);
    } catch (_) {
      return m;
    }
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() => _checkingAdmin = true);
    _isAdmin = await _repo.isAdmin();
    setState(() => _checkingAdmin = false);

    await _loadProjects();
  }

  Future<void> _openIncomeListSheet() async {
    if (_selectedProject == null || _selectedMonth == null) return;
    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => IncomeListSheet(
        projectId: _selectedProject!,
        monthId: _selectedMonth!,
      ),
    );
  }

  Future<void> _loadProjects() async {
    setState(() {
      _loadingProjects = true;
      _error = null;
    });
    try {
      final ids = await _repo.fetchProjects();
      setState(() {
        _projects
          ..clear()
          ..addAll(ids);
        _loadingProjects = false;
      });
    } catch (e) {
      setState(() {
        _loadingProjects = false;
        _error = 'Failed to load projects: $e';
      });
    }
  }

  Future<void> _loadMonthsForProject(String projectId) async {
    setState(() {
      _loadingMonths = true;
      _months.clear();
      _selectedMonth = null;
      _error = null;
    });
    try {
      final arr = await _repo.fetchMonths(projectId);
      setState(() {
        _months.addAll(arr);
        _loadingMonths = false;
      });
    } catch (e) {
      setState(() {
        _loadingMonths = false;
        _error = 'Failed to load months: $e';
      });
    }
  }

  Future<void> _loadTotals() async {
    final project = _selectedProject;
    final month = _selectedMonth;
    if (project == null || month == null) return;

    // ——— Gate: امنع تحميل تقرير الشهر الحالي لغير الأدمن قبل موعد الإصدار ———
    final blockedForNonAdmins =
        !_isAdmin && _isCurrentMonthId(month) && !_isReleasedForEveryone(month);
    if (blockedForNonAdmins) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تقرير هذا الشهر قيد التجهيز. سيكون متاحًا بتاريخ ${_formatReleaseDate(month)}.')),
      );
      return;
    }

    setState(() {
      _loadingTotals = true;
      _totalIncome = 0;
      _totalExpenses = 0;
      _error = null;
    });

    try {
      final totals = await _repo.calcTotals(project: project, month: month);
      setState(() {
        _totalIncome = totals.income;
        _totalExpenses = totals.expenses;
        _loadingTotals = false;
      });
    } catch (e) {
      setState(() {
        _loadingTotals = false;
        _error = 'Failed to load totals: $e';
      });
    }
  }

  Future<void> _openAddExpenseSheet() async {
    if (!_isAdmin) return;
    if (_selectedProject == null || _selectedMonth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select project & month first')),
      );
      return;
    }
    final added = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => AddExpenseSheet(
        projectId: _selectedProject!,
        monthId: _selectedMonth!,
      ),
    );
    if (added == true) await _loadTotals();
  }

  Future<void> _openExpensesListSheet() async {
    if (_selectedProject == null || _selectedMonth == null) return;
    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => ExpensesListSheet(
        projectId: _selectedProject!,
        monthId: _selectedMonth!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final net = _totalIncome - _totalExpenses;
    final currency = NumberFormat.currency(symbol: 'AED ', decimalDigits: 0);

    // احسب حالة المنع مرة واحدة لاستخدامها في عدة أماكن UI
    final bool isBlocked = (!_isAdmin &&
        _selectedMonth != null &&
        _isCurrentMonthId(_selectedMonth!) &&
        !_isReleasedForEveryone(_selectedMonth!));

    return Scaffold(
      appBar: AppBar(title: const Text('Project Reports')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Filters
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 260,
                  child: _loadingProjects
                      ? const SkeletonDropdown(label: 'Project')
                      : DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Project',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    value: _selectedProject,
                    items: _projects
                        .map((p) => DropdownMenuItem(value: p, child: Text(prettyProject(p))))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _selectedProject = v);
                      if (v != null) _loadMonthsForProject(v);
                    },
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: _loadingMonths
                      ? const SkeletonDropdown(label: 'Month')
                      : DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Month',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    value: _selectedMonth,
                    items: _months
                        .map((m) => DropdownMenuItem(
                      value: m,
                      child: Text(_prettyMonth(m)),
                    ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedMonth = v),
                  ),
                ),
                FilledButton.icon(
                  onPressed: (_selectedProject != null &&
                      _selectedMonth != null &&
                      !_loadingTotals &&
                      !isBlocked) // تعطيل لغير الأدمن في الشهر الجاري
                      ? _loadTotals
                      : null,
                  icon: const Icon(Icons.summarize),
                  label: const Text('Load Report'),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: (_selectedProject != null &&
                      _selectedMonth != null &&
                      !_loadingTotals &&
                      !isBlocked) // كذلك هنا
                      ? _loadTotals
                      : null,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (_error != null) ErrorBanner(message: _error!),

            if (!_loadingMonths && _selectedProject != null && _months.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'No months found for this project.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

            const SizedBox(height: 12),

            if (isBlocked && _selectedMonth != null) ...[
              Card(
                color: Colors.amber.shade100,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.hourglass_bottom),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // English text
                            Text(
                              'The report for this month is still being prepared. '
                                  'It will be available on ${_formatReleaseDate(_selectedMonth!)}.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            // Arabic text
                            Text(
                              'تقرير هذا الشهر قيد التجهيز. سيكون متاحًا بتاريخ ${_formatReleaseDate(_selectedMonth!)}.',
                              style: Theme.of(context).textTheme.bodyMedium,
                              textAlign: TextAlign.start,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
        // Totals
            if (_loadingTotals)
              const TotalsSkeleton()
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 320,
                    child: TotalCard(
                      title: 'Total Income',
                      value: currency.format(_totalIncome),
                      icon: Icons.arrow_downward_rounded,
                      color: Colors.green,
                      onTap: (_selectedProject != null &&
                          _selectedMonth != null &&
                          _totalIncome > 0 &&
                          !isBlocked) // منع فتح الليست في الشهر الجاري لغير الأدمن
                          ? _openIncomeListSheet
                          : null,
                      tooltip: 'Tap to view income for ${_selectedMonth ?? ''}',
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    child: TotalCard(
                      title: 'Total Expenses',
                      value: currency.format(_totalExpenses),
                      icon: Icons.arrow_upward_rounded,
                      color: Colors.red,
                      onTap: (_selectedProject != null &&
                          _selectedMonth != null &&
                          _totalExpenses > 0 &&
                          !isBlocked)
                          ? _openExpensesListSheet
                          : null,
                      tooltip: 'Tap to view expenses for ${_selectedMonth ?? ''}',
                    ),
                  ),
                  SizedBox(
                    width: 320,
                    child: TotalCard(
                      title: 'Net Income',
                      value: currency.format(net),
                      icon: Icons.stacked_bar_chart_rounded,
                      color: net >= 0 ? Colors.teal : Colors.orange,
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 16),

            Expanded(
              child: ChartsArea(
                // لو الشهر محجوب لغير الأدمن: امنع عرض الشارتس
                hasSelection: _selectedProject != null &&
                    _selectedMonth != null &&
                    !isBlocked,
                project: _selectedProject,
                month: _selectedMonth,
                income: _totalIncome,
                expenses: _totalExpenses,
              ),
            ),

            if (!_checkingAdmin && _isAdmin)
              SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: FilledButton.icon(
                      onPressed: _openAddExpenseSheet,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Expense'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
