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
  });

  final List<String> labels;
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onChanged;
  final int columns;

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
    return Material(
      color: on ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onChanged(i),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: on ? AppColors.primary : AppColors.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${counts[i]}',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : AppColors.slate900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                labels[i],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: on ? Colors.white.withValues(alpha: 0.92) : AppColors.slate500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
