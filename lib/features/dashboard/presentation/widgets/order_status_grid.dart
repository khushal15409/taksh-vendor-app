import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// All order status tabs on one screen: a 3 x 2 grid (count on top, label below).
/// Replaces the scrolling chip row on the dashboard so nothing is hidden off-screen.
class OrderStatusGrid extends StatelessWidget {
  const OrderStatusGrid({
    super.key,
    required this.labels,
    required this.counts,
    required this.selected,
    required this.onChanged,
    this.columns = 3,
    this.icons,
    this.colors,
  });

  final List<String> labels;
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onChanged;
  final int columns;

  /// Optional small icon + accent colour per tab (dashboard uses them).
  final List<IconData>? icons;
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final rows = (labels.length / columns).ceil();
    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: 8),
                Expanded(
                  child: r * columns + c < labels.length ? _tile(r * columns + c) : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _tile(int i) {
    final on = i == selected;
    final accent = (colors != null && i < colors!.length) ? colors![i] : AppColors.primary;
    final icon = (icons != null && i < icons!.length) ? icons![i] : null;
    return Material(
      color: on ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onChanged(i),
        child: Container(
          height: icon == null ? 54 : 64,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? AppColors.primary : AppColors.line),
            boxShadow: on
                ? const [BoxShadow(color: Color(0x40F49A00), blurRadius: 12, offset: Offset(0, 4))]
                : const [BoxShadow(color: Color(0x080F172A), blurRadius: 6, offset: Offset(0, 2))],
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: on ? Colors.white.withValues(alpha: 0.22) : accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: on ? Colors.white : accent),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: icon == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${counts[i]}',
                      style: TextStyle(
                        fontSize: 17,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: on ? Colors.white : AppColors.slate900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: icon == null ? Alignment.center : Alignment.centerLeft,
                      child: Text(
                        labels[i],
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: on ? Colors.white.withValues(alpha: 0.92) : AppColors.slate500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card with a status-coloured strip on its left edge: the modern card used by orders and products.
class AccentCard extends StatelessWidget {
  const AccentCard({
    super.key,
    required this.accent,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  final Color accent;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 20, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5, color: accent),
                Expanded(child: Padding(padding: padding, child: child)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The web panel's status buttons: two per row, icon + name + count badge.
/// The selected one is solid orange with a white badge. Used by the dashboard and the products screen.
class StatusPillGrid extends StatelessWidget {
  const StatusPillGrid({
    super.key,
    required this.labels,
    required this.icons,
    required this.counts,
    required this.selected,
    required this.onChanged,
    this.columns = 2,
    this.rowSizes,
  });

  /// Optional buttons per row (e.g. [4, 3]); every row then fills the full width.
  final List<int>? rowSizes;

  /// Buttons per row (2 on the dashboard; 3 on the products screen, where they get a tighter look).
  final int columns;
  final List<String> labels;
  final List<IconData> icons;
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final sizes = rowSizes ?? [for (var i = 0; i < labels.length; i += columns) columns];
    final gap = _compact ? 8.0 : 10.0;
    var start = 0;
    final rows = <Widget>[];
    for (final n in sizes) {
      final end = (start + n).clamp(0, labels.length);
      if (start >= end) break;
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
      // Default rows keep the column width, so a short last row leaves a gap (as before).
      final pad = rowSizes == null ? n - (end - start) : 0;
      rows.add(Row(
        children: [
          for (var i = start; i < end; i++) ...[
            if (i > start) SizedBox(width: gap),
            Expanded(child: _pill(i)),
          ],
          for (var k = 0; k < pad; k++) ...[SizedBox(width: gap), const Expanded(child: SizedBox.shrink())],
        ],
      ));
      start = end;
    }
    return Column(children: rows);
  }

  bool get _compact => columns > 2 || (rowSizes?.any((n) => n > 2) ?? false);

  Widget _pill(int i) {
    final on = i == selected;
    return GestureDetector(
      onTap: () => onChanged(i),
      child: Container(
        height: _compact ? 42 : 46,
        padding: EdgeInsets.symmetric(horizontal: _compact ? 8 : 12),
        decoration: BoxDecoration(
          gradient: on
              ? const LinearGradient(colors: [Color(0xFFFFB63D), AppColors.primary], begin: Alignment.topCenter, end: Alignment.bottomCenter)
              : null,
          color: on ? null : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? AppColors.primary : AppColors.line),
          boxShadow: on
              ? const [BoxShadow(color: Color(0x40F49A00), blurRadius: 10, offset: Offset(0, 4))]
              : const [BoxShadow(color: Color(0x0A0F172A), blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_compact) ...[
              Icon(icons[i], size: 18, color: on ? Colors.white : AppColors.slate700),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  labels[i],
                  maxLines: 1,
                  style: TextStyle(fontSize: _compact ? 12.5 : 13.5, fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.slate700),
                ),
              ),
            ),
            SizedBox(width: _compact ? 5 : 7),
            Container(
              constraints: const BoxConstraints(minWidth: 24),
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? Colors.white : const Color(0xFFE8EDF3),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text('${counts[i]}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? AppColors.primaryDark : AppColors.slate700)),
            ),
          ],
        ),
      ),
    );
  }
}
