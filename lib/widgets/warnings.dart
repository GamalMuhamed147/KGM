import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kgm_real_estate/screens/pdc_cheques/pdc_cheques_screen.dart';
import '../screens/renewals_screen.dart';

class AlertsAccordion extends StatelessWidget {
  final int chequesCount;
  final double chequesTotal;
  final int flatsToRenew;
  final String monthName;

  const AlertsAccordion({
    super.key,
    required this.chequesCount,
    required this.chequesTotal,
    required this.flatsToRenew,
    required this.monthName,
  });

  bool get _hasAny =>
      (chequesCount > 0) || (flatsToRenew > 0);

  @override
  Widget build(BuildContext context) {
    if (!_hasAny) return const SizedBox.shrink();

    return Column(
      children: [
        if (chequesCount > 0)
          _AlertCard(
            color: Colors.amber,
            icon: Icons.warning_amber_rounded,
            title: 'Cheques due in $monthName',
            subtitle:
            '${NumberFormat.compact().format(chequesCount)} cheque(s) • AED ${NumberFormat('#,##0.##').format(chequesTotal)}',
            badgeText: chequesCount.toString(),
            body: Column(
              children: [
                _lineItem(
                  context,
                  icon: Icons.payments_outlined,
                  title:
                  'Total due this month: AED ${NumberFormat('#,##0.##').format(chequesTotal)}',
                  caption: '$chequesCount cheque(s)',
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PdcChequesScreen()),
                      );
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open PDC Cheques'),
                  ),
                ),
              ],
            ),
          ),

        if (flatsToRenew > 0) const SizedBox(height: 10),

        if (flatsToRenew > 0)
          _AlertCard(
            color: Colors.blue,
            icon: Icons.event_repeat,
            title: 'Contracts to renew (next month)',
            subtitle: '$flatsToRenew contract(s) pending',
            badgeText: flatsToRenew.toString(),
            body: Column(
              children: [
                _lineItem(
                  context,
                  icon: Icons.info_outline,
                  title: 'Renewal tasks scheduled for next month',
                  caption: '$flatsToRenew contract(s)',
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const RenewalsScreen()),
                      );
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open Renewals'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static Widget _lineItem(
      BuildContext context, {
        required IconData icon,
        required String title,
        String? caption,
      }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.bodyMedium),
              if (caption != null)
                Text(
                  caption,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AlertCard extends StatefulWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeText;
  final Widget body;

  const _AlertCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.body,
  });

  @override
  State<_AlertCard> createState() => _AlertCardState();
}

class _AlertCardState extends State<_AlertCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            // Header
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      widget.color.withOpacity(0.10),
                      widget.color.withOpacity(0.02),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Row(
                  children: [
                    // Left accent bar
                    Container(
                      width: 4,
                      height: 36,
                      decoration: BoxDecoration(
                        color: widget.color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 12),
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: widget.color.withOpacity(0.14),
                      child: Icon(widget.icon, color: widget.color, size: 18),
                    ),
                    const SizedBox(width: 10),

                    // Title & subtitle
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Badge
                    _CountBadge(text: widget.badgeText),

                    const SizedBox(width: 8),
                    Icon(
                      _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),

            // Body
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: widget.body,
              ),
              crossFadeState:
              _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 200),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final String text;
  const _CountBadge({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
