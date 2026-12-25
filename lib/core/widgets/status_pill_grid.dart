import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The app's count buttons: colourful icon on the left, name and number on the right, on a soft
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
                Expanded(
                  child: r * columns + c < labels.length
                      ? _card(r * columns + c)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _card(int i) {
    final on = i == selected || i == alsoSelected;
    final accent = colors != null && i < colors!.length
        ? colors![i]
        : _palette[i % _palette.length];
    // Four in a row, or a long number in three, leaves no room beside the name: the count goes under it.
    final tight = columns > 3 || (columns == 3 && '${counts[i]}'.length > 3);
    final label = labels[i];
    // Longer names with several words break onto two lines instead of shrinking.
    final space = label.indexOf(' ');
    final text = !tight && label.length > 10 && space > 0
        ? label.replaceFirst(' ', '\n')
        : label;

    final name = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          fontSize: tight ? 10.5 : 11.5,
          height: 1.15,
          fontWeight: FontWeight.w700,
          color: on ? Colors.white : AppColors.slate900,
        ),
      ),
    );
    final number = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '${counts[i]}',
        maxLines: 1,
        style: TextStyle(
          fontSize: tight ? 13 : 12,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: on && !tight
              ? AppColors.primaryDark
              : (on ? Colors.white : AppColors.slate900),
        ),
      ),
    );

    return Semantics(
      selected: on,
      button: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(i),
        child: Container(
          height: 42,
          padding: EdgeInsets.symmetric(horizontal: tight ? 4 : 6),
          decoration: BoxDecoration(
            gradient: on
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF45A9E6), AppColors.primary],
                  )
                : null,
            color: on
                ? null
                : Color.alphaBlend(
                    accent.withValues(alpha: 0.07),
                    Colors.white,
                  ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: on ? AppColors.primary : accent.withValues(alpha: 0.25),
            ),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Icon(
                icons[i],
                size: tight ? 15 : 17,
                color: on ? Colors.white : accent,
              ),
              SizedBox(width: tight ? 3 : 5),
              if (tight)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, number],
                  ),
                )
              else ...[
                Expanded(child: name),
                const SizedBox(width: 3),
                Container(
                  constraints: const BoxConstraints(minWidth: 21, maxWidth: 92),
                  height: 21,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: on ? Colors.white : accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(widthFactor: 1, child: number),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
