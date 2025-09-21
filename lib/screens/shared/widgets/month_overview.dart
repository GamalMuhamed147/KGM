import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../utils/date_ranges.dart';

class MonthOverview<T> extends StatefulWidget {
  final List<T> items;
  final DateTime Function(T) getDate;
  final num Function(T) getAmount;
  final bool Function(T) isPaid;
  final void Function(MonthRange range)? onSelect;

  const MonthOverview({
    super.key,
    required this.items,
    required this.getDate,
    required this.getAmount,
    required this.isPaid,
    this.onSelect,
  });

  @override
  State<MonthOverview<T>> createState() => _MonthOverviewState<T>();
}

class _MonthOverviewState<T> extends State<MonthOverview<T>> {
  bool _hover1 = false, _hover2 = false;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'en_AE', symbol: 'AED ');
    final now = DateTime.now();
    final cur = currentMonthRange(now);
    final nxt = nextMonthRange(now);

    Stats s(MonthRange r) {
      final monthItems = widget.items.where((x) {
        final d = widget.getDate(x);
        return !widget.isPaid(x) && !d.isBefore(r.start) && !d.isAfter(r.end);
      });
      final count = monthItems.length;
      final total = monthItems.fold<num>(0, (s, x) => s + widget.getAmount(x));
      return Stats(count: count, total: total);
    }

    final curStats = s(cur);
    final nxtStats = s(nxt);

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _MonthCard(
          title: DateFormat.yMMMM().format(cur.start),
          count: curStats.count,
          totalText: fmt.format(curStats.total),
          hover: _hover1,
          onHover: (h) => setState(() => _hover1 = h),
          onTap: widget.onSelect == null ? null : () => widget.onSelect!(cur),
        ),
        _MonthCard(
          title: DateFormat.yMMMM().format(nxt.start),
          count: nxtStats.count,
          totalText: fmt.format(nxtStats.total),
          hover: _hover2,
          onHover: (h) => setState(() => _hover2 = h),
          onTap: widget.onSelect == null ? null : () => widget.onSelect!(nxt),
        ),
      ],
    );
  }
}

class _MonthCard extends StatelessWidget {
  final String title;
  final int count;
  final String totalText;
  final VoidCallback? onTap;
  final bool hover;
  final ValueChanged<bool> onHover;

  const _MonthCard({
    required this.title,
    required this.count,
    required this.totalText,
    this.onTap,
    required this.hover,
    required this.onHover,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        width: 360,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: hover ? cs.surfaceContainerHighest : cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.outlineVariant, width: 1),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(hover ? .08 : .03), blurRadius: hover ? 12 : 6, offset: Offset(0, hover ? 6 : 2)),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outlineVariant),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.calendar_month, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text('Unpaid cheques: ', style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                        Text('$count', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Total', style: text.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                  Text(totalText, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Stats {
  final int count;
  final num total;
  const Stats({required this.count, required this.total});
}
