import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/mbz_flat_model.dart';
import 'flat_detail_screen.dart';

/// ---------- Helpers (top-level) ----------

String displayTitle(String flatNo) {
  final low = flatNo.toLowerCase();
  if (low.contains('shop') || low.contains('flat')) return flatNo;
  return 'Flat No\n$flatNo';
}

/// حالة الشقة حسب تاريخ نهاية العقد
_Status flatStatus(DateTime? endDate, DateTime now) {
  if (endDate == null) return const _Status('', _BannerTone.neutral);

  final startOfThisMonth = DateTime(now.year, now.month, 1);
  final startOfNextMonth = DateTime(now.year, now.month + 1, 1);
  final startOfMonthAfterNext = DateTime(now.year, now.month + 2, 1);

  if (endDate.isBefore(startOfThisMonth)) {
    return const _Status('Expired', _BannerTone.danger);
  }
  if (!endDate.isBefore(startOfThisMonth) && endDate.isBefore(startOfNextMonth)) {
    return const _Status('Due', _BannerTone.warning);
  }
  if (!endDate.isBefore(startOfNextMonth) && endDate.isBefore(startOfMonthAfterNext)) {
    return const _Status('Next', _BannerTone.warning);
  }
  return const _Status('', _BannerTone.success); // لا تظهر بادج في الحالة العادية
}

/// ---------------- Screen -----------------
class AlMenhalyBuildingScreen extends StatefulWidget {
  const AlMenhalyBuildingScreen({super.key});

  @override
  State<AlMenhalyBuildingScreen> createState() => _AlMenhalyBuildingScreenState();
}

class _AlMenhalyBuildingScreenState extends State<AlMenhalyBuildingScreen>
    with TickerProviderStateMixin {
  // Firestore refs
  static final _flatsRef = FirebaseFirestore.instance
      .collection('projects')
      .doc('Al_Menhaly_Building')
      .collection('flats');

  static final _receiptChequesQuery = FirebaseFirestore.instance
      .collection('Receipt_Cheques')
      .where('project', isEqualTo: 'Al Menhaly Building')
      .where('isPaid', isEqualTo: false);

  static final _pdcChequesQuery = FirebaseFirestore.instance
      .collection('PDC_Cheques')
      .where('project', isEqualTo: 'Al Menhaly Building')
      .where('paid', isEqualTo: false);

  final _currency = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Al Menhaly Building'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _flatsRef.orderBy('endDate').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const _SkeletonLoader();
          }
          if (snap.hasError) {
            return _errorState('Failed to load flats: ${snap.error}');
          }
          if (!snap.hasData) {
            return _emptyState('No data found');
          }

          final flats = snap.data!.docs.map(MbzFlat.fromDoc).toList()
            ..sort((a, b) => a.flatNo.compareTo(b.flatNo));

          final totalRent = flats.fold<num>(0, (s, f) => s + (f.amount));
          final totalDeposit = flats.fold<num>(0, (s, f) => s + (f.securityDeposit));

          final thisMonthFlats = flats.where((f) =>
          f.endDate != null &&
              f.endDate!.year == now.year &&
              f.endDate!.month == now.month).toList();

          final nextMonthFlats = flats.where((f) =>
          f.endDate != null &&
              f.endDate!.year == next.year &&
              f.endDate!.month == next.month).toList();

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header Stats
                  _summaryHeader(
                    owner: 'Khalid Mohamed Bakheet Tanaf Al Menhali',
                    totalRent: _currency.format(totalRent),
                    totalDeposit: _currency.format(totalDeposit),
                  ),
                  const SizedBox(height: 12),

                  // Contract warnings
                  if (thisMonthFlats.isNotEmpty)
                    _warningBanner(
                      '${thisMonthFlats.length} contract${thisMonthFlats.length > 1 ? 's' : ''} expire this month',
                      icon: Icons.event_busy,
                      tone: _BannerTone.info,
                    ),
                  if (nextMonthFlats.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _warningBanner(
                      '${nextMonthFlats.length} contract${nextMonthFlats.length > 1 ? 's' : ''} expire next month',
                      icon: Icons.event_available,
                      tone: _BannerTone.info,
                    ),
                  ],
                  if (thisMonthFlats.isNotEmpty || nextMonthFlats.isNotEmpty)
                    const SizedBox(height: 12),

                  // PDC warnings + card
                  _ChequesWarnings(
                    query: _pdcChequesQuery,
                    currency: _currency,
                    tone: _BannerTone.danger,
                  ),
                  const SizedBox(height: 8),
                  _ChequesCard(
                    title: 'PDC Cheques',
                    query: _pdcChequesQuery,
                    currency: _currency,
                    hideIfEmpty: false, // يظل ظاهر حتى لو فاضي
                  ),
                  const SizedBox(height: 12),

                  // Receipt warnings + card (يختفي الكارد إن كان فاضي)
                  _ChequesWarnings(
                    query: _receiptChequesQuery,
                    currency: _currency,
                    tone: _BannerTone.success,
                    receiveMode: true,
                  ),
                  const SizedBox(height: 8),
                  _ChequesCard(
                    title: 'Receipt Cheques',
                    query: _receiptChequesQuery,
                    currency: _currency,
                    hideIfEmpty: true, // <<< المطلوب
                  ),
                  const SizedBox(height: 16),

                  // Flats section (stateful & isolated)
                  _sectionHeader(title: 'Flats (${flats.length})'),
                  _FlatsSection(flats: flats),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ----- UI bits -----

  Widget _summaryHeader({
    required String owner,
    required String totalRent,
    required String totalDeposit,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEEF5FF), Color(0xFFE9FFF3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Project Overview',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black87)),
          const SizedBox(height: 6),
          const Text('Khalid Mohamed Bakheet Tanaf Al Menhali',
              style: TextStyle(fontSize: 14, color: Colors.black87)),
          const SizedBox(height: 12),
          Row(
            children: [
              _statPill(label: 'Total Rent', value: totalRent, icon: Icons.account_balance_wallet),
              const SizedBox(width: 10),
              _statPill(label: 'Total S.D', value: totalDeposit, icon: Icons.lock_outline),
            ],
          )
        ],
      ),
    );
  }

  Widget _statPill({required String label, required String value, required IconData icon}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Colors.black87),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 2),
                  Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _warningBanner(String text, {required IconData icon, required _BannerTone tone}) {
    final colors = _bannerColors(context, tone);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.fg),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87))),
        ],
      ),
    );
  }

  Widget _sectionHeader({required String title, Widget? trailing}) {
    return Row(
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Colors.black87)),
        const Spacer(),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _emptyState(String msg) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(msg, style: const TextStyle(fontSize: 16)),
    ),
  );

  Widget _errorState(String msg) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(msg, style: const TextStyle(fontSize: 16, color: Colors.red)),
    ),
  );

  // ----- Nested widgets -----

  // Cheques warnings block (current + next month)
  Widget _ChequesWarnings({
    required Query query,
    required NumberFormat currency,
    required _BannerTone tone,
    bool receiveMode = false,
  }) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (ctx, ss) {
        if (!ss.hasData) return const SizedBox.shrink();
        final all = ss.data!.docs.map((d) => d.data() as Map<String, dynamic>).toList();

        List<Map<String, dynamic>> byMonth(DateTime m) => all.where((chq) {
          final d = (chq['date'] as Timestamp).toDate();
          return d.year == m.year && d.month == m.month;
        }).toList();

        final current = byMonth(now);
        final upcoming = byMonth(next);

        final widgets = <Widget>[];
        if (current.isNotEmpty) {
          final sum = current.fold<num>(0, (s, ch) => s + (ch['amount'] ?? 0));
          widgets.add(_warningBanner(
            'You have ${current.length} ${receiveMode ? 'receipt' : 'PDC'} cheque${current.length > 1 ? 's' : ''} this month totaling ${currency.format(sum)}',
            icon: receiveMode ? Icons.download_done : Icons.upload_file,
            tone: tone,
          ));
        }
        if (upcoming.isNotEmpty) {
          final sum = upcoming.fold<num>(0, (s, ch) => s + (ch['amount'] ?? 0));
          widgets.add(Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _warningBanner(
              'Next month: ${upcoming.length} cheque${upcoming.length > 1 ? 's' : ''} totaling ${currency.format(sum)}',
              icon: Icons.schedule,
              tone: tone,
            ),
          ));
        }
        return widgets.isEmpty ? const SizedBox.shrink() : Column(children: widgets);
      },
    );
  }
}

// ---------------- Cheques Card (STATEFUL) ----------------

class _ChequesCard extends StatefulWidget {
  final String title;
  final Query query;
  final NumberFormat currency;
  final bool hideIfEmpty;

  const _ChequesCard({
    required this.title,
    required this.query,
    required this.currency,
    this.hideIfEmpty = false,
    super.key,
  });

  @override
  State<_ChequesCard> createState() => _ChequesCardState();
}

class _ChequesCardState extends State<_ChequesCard> with TickerProviderStateMixin {
  bool _showDetails = false;

  // pill لإظهار الإجمالي
  Widget _totalPillLocal(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: StreamBuilder<QuerySnapshot>(
          stream: widget.query.snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.all(12.0),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final cheques = snap.data!.docs
                .map((d) => d.data() as Map<String, dynamic>)
                .toList();

            if (widget.hideIfEmpty && cheques.isEmpty) {
              // إخفاء الكارد بالكامل لو فاضي (مطلوب للـ Receipt Cheques)
              return const SizedBox.shrink();
            }

            cheques.sort((a, b) {
              final da = (a['date'] as Timestamp).toDate();
              final db = (b['date'] as Timestamp).toDate();
              return da.compareTo(db);
            });

            final total = cheques.fold<num>(0, (s, c) => s + (c['amount'] ?? 0));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    _totalPillLocal(widget.currency.format(total)),
                    IconButton(
                      tooltip: _showDetails ? 'Hide details' : 'Show details',
                      onPressed: () => setState(() => _showDetails = !_showDetails),
                      icon: Icon(_showDetails ? Icons.expand_less : Icons.expand_more),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeInOut,
                  child: !_showDetails
                      ? const SizedBox.shrink()
                      : (cheques.isEmpty
                      ? const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'No cheques available.',
                      style: TextStyle(fontStyle: FontStyle.italic, color: Colors.black54),
                    ),
                  )
                      : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 10),
                    itemCount: cheques.length,
                    separatorBuilder: (_, __) => const Divider(height: 12),
                    itemBuilder: (_, i) {
                      final chq = cheques[i];
                      final date = (chq['date'] as Timestamp).toDate();
                      final chequeNo = chq['chequeNo']?.toString() ?? 'N/A';
                      final amount = chq['amount'] ?? 0;
                      final desc = chq['description'] ?? '-';
                      return ListTile(
                        visualDensity: VisualDensity.compact,
                        dense: true,
                        leading: const Icon(Icons.receipt_long),
                        title: Text(
                          widget.currency.format(amount),
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black87),
                        ),
                        subtitle: Text('${DateFormat.yMMMd().format(date)} • $desc'),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            border: Border.all(color: Theme.of(context).dividerColor),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text('No. $chequeNo', style: const TextStyle(fontSize: 12)),
                        ),
                      );
                    },
                  )),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// ---------------- Flats Section (STATEFUL & ISOLATED) ----------------

class _FlatsSection extends StatefulWidget {
  final List<MbzFlat> flats;
  const _FlatsSection({super.key, required this.flats});

  @override
  State<_FlatsSection> createState() => _FlatsSectionState();
}

class _FlatsSectionState extends State<_FlatsSection>
    with AutomaticKeepAliveClientMixin {
  bool _expanded = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final now = DateTime.now();

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                const Text('Flats', style: TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(
                  tooltip: _expanded ? 'Collapse' : 'Expand',
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 220),
              crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: widget.flats.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.05,
                  ),
                  itemBuilder: (context, i) {
                    final f = widget.flats[i];
                    final status = flatStatus(f.endDate, now);
                    final title = displayTitle(f.flatNo);
                    return _FlatTile(
                      title: title,
                      badge: status.label, // فاضية في الحالة العادية
                      tone: status.tone,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FlatDetailScreen(
                              flat: f,
                              projectId: 'Al_Menhaly_Building',
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------- Small components / models -------

class _FlatTile extends StatelessWidget {
  final String title;
  final String badge; // قد تكون فاضية
  final _BannerTone tone;
  final VoidCallback onTap;

  const _FlatTile({
    super.key,
    required this.title,
    required this.badge,
    required this.tone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _bannerColors(context, tone);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700, color: colors.fg),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: badge.isEmpty
                  ? const SizedBox.shrink()
                  : Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.fg.withOpacity(.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(badge, style: TextStyle(fontSize: 11, color: colors.fg, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonLoader extends StatelessWidget {
  const _SkeletonLoader();

  @override
  Widget build(BuildContext context) {
    Widget bar() => Container(
      height: 14,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(8, (_) => bar()),
      ),
    );
  }
}

enum _BannerTone { info, success, warning, danger, neutral }

class _BannerPalette {
  final Color bg;
  final Color fg;
  final Color border;
  const _BannerPalette(this.bg, this.fg, this.border);
}

_BannerPalette _bannerColors(BuildContext context, _BannerTone tone) {
  switch (tone) {
    case _BannerTone.info:
      return _BannerPalette(Colors.blue.shade50, Colors.blue.shade700, Colors.blue.shade200);
    case _BannerTone.success:
      return _BannerPalette(Colors.green.shade50, Colors.green.shade700, Colors.green.shade200);
    case _BannerTone.warning:
      return _BannerPalette(Colors.orange.shade50, Colors.orange.shade700, Colors.orange.shade200);
    case _BannerTone.danger:
      return _BannerPalette(Colors.red.shade50, Colors.red.shade700, Colors.red.shade200);
    case _BannerTone.neutral:
      return _BannerPalette(Colors.grey.shade100, Colors.grey.shade700, Colors.grey.shade300);
  }
}

class _Status {
  final String label;
  final _BannerTone tone;
  const _Status(this.label, this.tone);
}

// ------------------ Existing enum ------------------
enum ChequeFilter { all, thisMonth, nextMonth }
