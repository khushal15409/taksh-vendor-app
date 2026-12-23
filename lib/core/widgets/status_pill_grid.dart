import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The app's count cards: big colourful icon on the left, name and number on the right, on a soft
/// tint of the icon's colour. The selected card has a strong border of that colour.
///
/// [selected] = -1 and [onChanged] = null give plain, non-tappable summary cards.
class StatusPillGrid extends StatelessWidget {
  const StatusPillGrid({
    super.key,
    required this.labels,
    required this.icons,
    required this.counts,
    this.selected = -1,
    this.alsoSelected = -1,
    this.onChanged,
    this.columns = 3,
    this.colors,
  });

  final List<String> labels;
  final List<IconData> icons;

  /// Numbers or ready formatted text such as a rupee amount.
  final List<Object> counts;
  final int selected;

  /// A second highlighted card, for screens that filter by two things at once.
  final int alsoSelected;
  final ValueChanged<int>? onChanged;
  final int columns;
  final List<Color>? colors;

  static const List<Color> _palette = [
    Color(0xFFF97316),
    Color(0xFF16A34A),
    Color(0xFF9333EA),
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFFDC2626),
    Color(0xFFDB2777),
  ];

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
                Expanded(child: r * columns + c < labels.length ? _card(r * columns + c) : const SizedBox.shrink()),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _card(int i) {
    final on = i == selected || i == alsoSelected;
    final accent = colors != null && i < colors!.length ? colors![i] : _palette[i % _palette.length];
    return Semantics(
      selected: on,
      button: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(i),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Color.alphaBlend(accent.withValues(alpha: on ? 0.18 : 0.07), Colors.white),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: on ? 1 : 0.20), width: on ? 2 : 1),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: on ? 0.22 : 0.06), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Icon(icons[i], size: 26, color: accent),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(labels[i],
                          maxLines: 1,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('${counts[i]}',
                          maxLines: 1,
                          style: const TextStyle(fontSize: 19, height: 1.2, fontWeight: FontWeight.w800, color: AppColors.slate900)),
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
