import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Filter sheet of the dashboard order list. Pops with [delivery, date, sort] (API values), or null if closed.
class OrderFilterSheet extends StatefulWidget {
  const OrderFilterSheet({super.key, required this.delivery, required this.date, required this.sort});
  final String delivery;
  final String date;
  final String sort;

  @override
  State<OrderFilterSheet> createState() => _OrderFilterSheetState();
}

class _OrderFilterSheetState extends State<OrderFilterSheet> {
  late String delivery = widget.delivery;
  late String date = widget.date;
  late String sort = widget.sort;

  static const _deliveries = [('all', 'All'), ('standard', 'Standard'), ('quick', '30 min')];
  static const _dates = [('', 'Any time'), ('today', 'Today'), ('yesterday', 'Yesterday'), ('7d', 'Last 7 days'), ('month', 'This month')];
  static const _sorts = [('', 'Newest first'), ('oldest', 'Oldest first'), ('amount_high', 'You get: high to low'), ('amount_low', 'You get: low to high')];

  Widget _group(String title, List<(String, String)> options, String value, ValueChanged<String> onPick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.slate900)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in options)
                GestureDetector(
                  onTap: () => setState(() => onPick(o.$1)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: value == o.$1 ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: value == o.$1 ? AppColors.primary : AppColors.line),
                    ),
                    child: Text(o.$2,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: value == o.$1 ? Colors.white : AppColors.slate700)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Filter orders', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 6),
            _group('Delivery', _deliveries, delivery, (v) => delivery = v),
            _group('Placed', _dates, date, (v) => date = v),
            _group('Sort by', _sorts, sort, (v) => sort = v),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() {
                      delivery = 'all';
                      date = '';
                      sort = '';
                    }),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, [delivery, date, sort]),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
