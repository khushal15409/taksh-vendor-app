import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wallet_entry.dart';

String _day(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// The chosen custom dates, e.g. "01/12/2026 - 15/12/2026".
String walletDates(WalletFilter f) => '${f.from == null ? '...' : _day(f.from!)} - ${f.to == null ? '...' : _day(f.to!)}';

/// Dates, delivery type (order money only) and status. Closes with the chosen [WalletFilter] on Apply.
class WalletFilterSheet extends StatefulWidget {
  const WalletFilterSheet({super.key, required this.list, required this.filter});
  final WalletList list;
  final WalletFilter filter;

  @override
  State<WalletFilterSheet> createState() => _WalletFilterSheetState();
}

class _WalletFilterSheetState extends State<WalletFilterSheet> {
  late WalletFilter f = widget.filter;

  void _set({WalletRange? range, DateTimeRange? dates, String? Function()? type, String? Function()? status}) {
    setState(() => f = WalletFilter(
          range: range ?? f.range,
          from: dates?.start ?? f.from,
          to: dates?.end ?? f.to,
          type: type == null ? f.type : type(),
          status: status == null ? f.status : status(),
          search: f.search,
        ));
  }

  Future<void> _pickRange(WalletRange range) async {
    if (range != WalletRange.custom) return _set(range: range);
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      // Pending is filtered by the day the row was made, so no list has rows after today.
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: f.from != null && f.to != null ? DateTimeRange(start: f.from!, end: f.to!) : null,
    );
    if (picked != null && mounted) _set(range: range, dates: picked);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Filters', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          _group('Dates', [
            for (final r in WalletRange.values)
              _chip(r == WalletRange.custom && f.range == r ? walletDates(f) : r.label, f.range == r, () => _pickRange(r)),
          ]),
          if (widget.list.hasOrders)
            _group('Delivery type', [
              _chip('All', f.type == null, () => _set(type: () => null)),
              for (final t in walletDeliveryTypes.entries) _chip(t.value, f.type == t.key, () => _set(type: () => t.key)),
            ]),
          _group('Status', [
            _chip('Any', f.status == null, () => _set(status: () => null)),
            for (final t in widget.list.statuses.entries) _chip(t.value, f.status == t.key, () => _set(status: () => t.key)),
          ]),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: () => Navigator.of(context).pop(f), child: const Text('Apply')),
          ),
        ],
      ),
    );
  }

  Widget _group(String title, List<Widget> chips) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate500)),
            const SizedBox(height: 4),
            Wrap(spacing: 8, children: chips),
          ],
        ),
      );

  Widget _chip(String label, bool on, VoidCallback onTap) => WalletChip(label: label, selected: on, onTap: onTap);
}

/// A choice in the app's colours. The chip theme sets no text colour, which leaves white on white.
class WalletChip extends StatelessWidget {
  const WalletChip({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(label, style: TextStyle(color: selected ? Colors.white : AppColors.slate700)),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      );
}
