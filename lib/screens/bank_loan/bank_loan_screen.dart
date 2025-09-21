import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// لو عامل التقسيم المقترح، استورد الملفات دي:
import 'data/bank_loan_repo.dart';
import 'data/formatters.dart';
import 'models/bank_loan.dart';
import 'models/installment.dart';
import 'widgets/atoms.dart';
import 'widgets/loan_header_card.dart';
import 'widgets/metric_card.dart';
import 'widgets/progress_card.dart';
import 'widgets/section_toggle.dart';
import 'widgets/installment_card.dart';

class BankLoanScreen extends StatefulWidget {
  const BankLoanScreen({super.key});

  @override
  State<BankLoanScreen> createState() => _BankLoanScreenState();
}

class _BankLoanScreenState extends State<BankLoanScreen> {
  bool _showInstallments = false;
  bool _showAmounts = true;
  bool _showOnlyUnpaid = false;

  late final BankLoanRepo repo;

  @override
  void initState() {
    super.initState();
    repo = BankLoanRepo(
      db: FirebaseFirestore.instance,
      loanDocId: 'kolkata_general',
    );
  }

  String _fmtAmount(num? v) =>
      _showAmounts ? Fmt.currency.format((v ?? 0).toDouble()) : '••••';

  String _fmtDate(dynamic value) {
    if (value is Timestamp) return Fmt.date.format(value.toDate());
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        title: Text(
          'Bank Loan',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip:
            _showOnlyUnpaid ? 'Show all installments' : 'Show only unpaid',
            icon: Icon(_showOnlyUnpaid
                ? Icons.filter_alt_off_outlined
                : Icons.filter_alt_outlined),
            onPressed: () => setState(() => _showOnlyUnpaid = !_showOnlyUnpaid),
          ),
          IconButton(
            tooltip: _showAmounts ? 'Hide amounts' : 'Show amounts',
            icon: Icon(
                _showAmounts ? Icons.visibility : Icons.visibility_off_rounded),
            onPressed: () => setState(() => _showAmounts = !_showAmounts),
          ),
        ],
      ),
      body: FutureBuilder<bool>(
        future: repo.isAdmin(),
        builder: (context, roleSnap) {
          if (roleSnap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (roleSnap.data != true) return const AccessDenied();

          return FutureBuilder<BankLoan?>(
            future: repo.fetchLoan(),
            builder: (context, loanSnapshot) {
              if (loanSnapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final loan = loanSnapshot.data;
              if (loan == null) {
                return const EmptyState(message: 'Loan data not found.');
              }

              // ثوابتك (ممكن ننقلها لفَيَربيز لو حابب)
              const regularInstallment = 78653.0;
              const finalInstallment = 85576.97;
              final totalPayable = (regularInstallment * 23) +
                  finalInstallment +
                  loan.initialFees;

              return StreamBuilder<List<Installment>>(
                stream: repo.watchInstallments(),
                builder: (context, instSnap) {
                  if (!instSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final list = instSnap.data!;

                  double paidInstallments = 0;
                  int paidCount = 0;
                  DateTime? nextDueDate;

                  final filtered = _showOnlyUnpaid
                      ? list.where((e) => !e.paid).toList()
                      : list;

                  for (final it in list) {
                    if (it.paid) {
                      paidCount++;
                      paidInstallments += it.installment;
                    } else {
                      nextDueDate ??= it.date?.toDate();
                    }
                  }

                  final totalPaid = loan.initialFees + paidInstallments;
                  final remaining =
                  (totalPayable - totalPaid).clamp(0, totalPayable);
                  final progress = totalPayable > 0
                      ? (totalPaid / totalPayable).clamp(0.0, 1.0)
                      : 0.0;

                  return LayoutBuilder(
                    builder: (context, c) {
                      final isWide = c.maxWidth >= 980;

                      return CustomScrollView(
                        slivers: [
                          // Header
                          SliverPadding(
                            padding:
                            const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            sliver: SliverToBoxAdapter(
                              child: LoanHeaderCard(
                                title: loan.productName,
                                financeNumber: loan.financeNumber,
                                maturity: _fmtDate(loan.maturityDate),
                                paymentFrequency: loan.paymentFrequency,
                              ),
                            ),
                          ),

                          // Metrics
                          SliverPadding(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 16),
                            sliver: SliverToBoxAdapter(
                              child: isWide
                                  ? Row(
                                children: [
                                  Expanded(
                                    child: MetricCard(
                                      label: 'Total Payable',
                                      value: _fmtAmount(totalPayable),
                                      icon: Icons
                                          .receipt_long_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: MetricCard(
                                      label: 'Paid',
                                      value: _fmtAmount(totalPaid),
                                      icon: Icons
                                          .payments_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: MetricCard(
                                      label: 'Remaining',
                                      value: _fmtAmount(remaining),
                                      icon: Icons
                                          .account_balance_wallet_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: MetricCard(
                                      label: 'Next Due',
                                      value: nextDueDate == null
                                          ? '—'
                                          : DateFormat('d MMM yyyy')
                                          .format(nextDueDate!),
                                      icon: Icons
                                          .event_available_outlined,
                                    ),
                                  ),
                                ],
                              )
                                  : Column(
                                children: [
                                  MetricCard(
                                    label: 'Total Payable',
                                    value: _fmtAmount(totalPayable),
                                    icon: Icons
                                        .receipt_long_outlined,
                                  ),
                                  const SizedBox(height: 12),
                                  MetricCard(
                                    label: 'Paid',
                                    value: _fmtAmount(totalPaid),
                                    icon: Icons.payments_outlined,
                                  ),
                                  const SizedBox(height: 12),
                                  MetricCard(
                                    label: 'Remaining',
                                    value: _fmtAmount(remaining),
                                    icon: Icons
                                        .account_balance_wallet_outlined,
                                  ),
                                  const SizedBox(height: 12),
                                  MetricCard(
                                    label: 'Next Due',
                                    value: nextDueDate == null
                                        ? '—'
                                        : DateFormat('d MMM yyyy')
                                        .format(nextDueDate!),
                                    icon: Icons
                                        .event_available_outlined,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Progress + details under it
                          SliverPadding(
                            padding:
                            const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  ProgressCard(
                                    progress: progress,
                                    paidText:
                                    '${_fmtAmount(totalPaid)} / ${_fmtAmount(totalPayable)}',
                                    disbursed:
                                    _fmtAmount(loan.disbursedAmount),
                                    initialFees:
                                    _fmtAmount(loan.initialFees),
                                    frequency: loan.paymentFrequency,
                                    tenor:
                                    '${loan.tenorMonths} months',
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 6,
                                    children: [
                                      KeyValue(
                                        label: 'Paid',
                                        value:
                                        '${_fmtAmount(totalPaid)} / ${_fmtAmount(totalPayable)}',
                                      ),
                                      KeyValue(
                                        label: 'Disbursed',
                                        value: _fmtAmount(
                                            loan.disbursedAmount),
                                      ),
                                      KeyValue(
                                        label: 'Initial Fees',
                                        value: _fmtAmount(
                                            loan.initialFees),
                                      ),
                                      KeyValue(
                                        label: 'Frequency',
                                        value: loan.paymentFrequency,
                                      ),
                                      KeyValue(
                                        label: 'Tenor',
                                        value:
                                        '${loan.tenorMonths} months',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Toggle & history
                          SliverPadding(
                            padding:
                            const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            sliver: SliverToBoxAdapter(
                              child: SectionToggle(
                                title:
                                'Installment History ($paidCount / 24 Paid${_showOnlyUnpaid ? ', showing unpaid' : ''})',
                                expanded: _showInstallments,
                                onTap: () => setState(() =>
                                _showInstallments =
                                !_showInstallments),
                              ),
                            ),
                          ),

                          if (_showInstallments)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 24),
                              sliver: SliverList.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                                itemBuilder: (context, i) {
                                  final it = filtered[i];
                                  final due = _fmtDate(it.date);
                                  return InstallmentCard(
                                    index: it.index,
                                    date: due,
                                    paid: it.paid,
                                    installmentText:
                                    _fmtAmount(it.installment),
                                    principalText:
                                    _fmtAmount(it.principal),
                                    profitText: _fmtAmount(it.profit),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
