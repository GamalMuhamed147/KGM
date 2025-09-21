import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/gestures.dart' show PointerSignalEvent, PointerScrollEvent;

class KgmBottomMenu extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onChanged;

  const KgmBottomMenu({
    super.key,
    required this.currentIndex,
    required this.onChanged,
  });

  @override
  State<KgmBottomMenu> createState() => _KgmBottomMenuState();
}

class _KgmBottomMenuState extends State<KgmBottomMenu> {
  // 4 عناصر في الصفحة
  static const int _perPage = 4;

  static const List<(_MenuIcon, String)> _items = [
    (_MenuIcon(Icons.dashboard_rounded), 'Home'),
    (_MenuIcon(Icons.home_work_rounded), 'Rent'),
    (_MenuIcon(Icons.receipt_long_rounded), 'PDC'),
    (_MenuIcon(Icons.payment_rounded), 'Receipt'),
    (_MenuIcon(Icons.update_rounded), 'Renewals'),
    (_MenuIcon(Icons.bar_chart_rounded), 'Reports'),
  ];

  late final int _pageCount = (_items.length / _perPage).ceil();
  late final PageController _pageController;

  int get _targetPageForCurrentIndex => widget.currentIndex ~/ _perPage;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _targetPageForCurrentIndex);
  }

  @override
  void didUpdateWidget(covariant KgmBottomMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    final target = _targetPageForCurrentIndex;
    if (_pageController.hasClients && _pageController.page?.round() != target) {
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (!_pageController.hasClients) return;
    final p = page.clamp(0, _pageCount - 1);
    _pageController.animateToPage(
      p,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _goPrev() => _goToPage((_pageController.page ?? _pageController.initialPage).floor() - 1);
  void _goNext() => _goToPage((_pageController.page ?? _pageController.initialPage).ceil() + 1);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // على الويب: نمنع السوايب الافتراضي ونستخدم أزرار + عجلة الماوس
    final physics = kIsWeb ? const NeverScrollableScrollPhysics() : const BouncingScrollPhysics();

    return SafeArea(
      top: false,
      child: Container(
        height: 92,
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withOpacity(0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
          border: Border.all(color: cs.outlineVariant.withOpacity(0.4)),
        ),
        child: Column(
          children: [
            // مساحة الأزرار (مع دعم عجلة الماوس على الويب)
            Expanded(
              child: _WheelListener(
                enabled: kIsWeb,
                onLeft: _goPrev,
                onRight: _goNext,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 56,
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _pageCount,
                        physics: physics,
                        itemBuilder: (context, page) {
                          final start = page * _perPage;
                          final end = math.min(start + _perPage, _items.length);
                          final slice = _items.sublist(start, end);

                          return Row(
                            children: List.generate(slice.length, (i) {
                              final globalIndex = start + i;
                              final selected = globalIndex == widget.currentIndex;
                              final (icon, label) = slice[i];
                              return Expanded(
                                child: _MenuItem(
                                  icon: icon.iconData,
                                  label: label,
                                  selected: selected,
                                  onTap: () => widget.onChanged(globalIndex),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),

                    // أزرار تنقّل للويب فقط
                    if (kIsWeb && _pageCount > 1) ...[
                      Positioned(
                        left: 0,
                        child: _ChevronButton(
                          icon: Icons.chevron_left_rounded,
                          onTap: _goPrev,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: _ChevronButton(
                          icon: Icons.chevron_right_rounded,
                          onTap: _goNext,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 6),

            // مؤشر صفحات قابل للضغط
            _Dots(
              controller: _pageController,
              count: _pageCount,
              activeColor: cs.primary,
              inactiveColor: cs.outlineVariant.withOpacity(0.6),
              onTapDot: _goToPage,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = selected ? cs.primary : cs.onSurfaceVariant;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? cs.primary.withOpacity(0.10) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textHeightBehavior: const TextHeightBehavior(applyHeightToFirstAscent: false),
              style: TextStyle(
                fontSize: 10.5,
                height: 1.0,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChevronButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ChevronButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: cs.surface.withOpacity(0.9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.outlineVariant.withOpacity(0.6)),
          ),
          child: Icon(icon, size: 22, color: cs.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Widget بسيط يلتقط حركة عجلة الماوس على الويب
class _WheelListener extends StatelessWidget {
  final bool enabled;
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final Widget child;

  const _WheelListener({
    required this.enabled,
    required this.onLeft,
    required this.onRight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return Listener(
      onPointerSignal: (PointerSignalEvent signal) {
        if (signal is PointerScrollEvent) {
          final dx = signal.scrollDelta.dx;
          final dy = signal.scrollDelta.dy;
          if (dx > 0 || dy > 0) {
            onRight();
          } else if (dx < 0 || dy < 0) {
            onLeft();
          }
        }
      },
      child: child,
    );
  }
}

class _Dots extends StatefulWidget {
  final PageController controller;
  final int count;
  final Color activeColor;
  final Color inactiveColor;
  final ValueChanged<int>? onTapDot;

  const _Dots({
    required this.controller,
    required this.count,
    required this.activeColor,
    required this.inactiveColor,
    this.onTapDot,
  });

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> {
  double _page = 0;

  @override
  void initState() {
    super.initState();
    _page = widget.controller.initialPage.toDouble();
    widget.controller.addListener(_listener);
  }

  void _listener() {
    if (!mounted) return;
    setState(() => _page = widget.controller.page ?? widget.controller.initialPage.toDouble());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: List.generate(widget.count, (i) {
        final isActive = (_page.round() == i);
        final w = isActive ? 14.0 : 7.0;
        return GestureDetector(
          onTap: widget.onTapDot == null ? null : () => widget.onTapDot!(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: w,
            height: 7,
            decoration: BoxDecoration(
              color: isActive ? widget.activeColor : widget.inactiveColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }),
    );
  }
}

class _MenuIcon {
  final IconData iconData;
  const _MenuIcon(this.iconData);
}
