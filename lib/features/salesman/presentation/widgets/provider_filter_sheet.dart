import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/provider_repository.dart';

/// Service, verification and status in one sheet (the web list's three drop-downs).
/// Answers with the filter to use, or null when it was closed.
Future<ProviderFilter?> showProviderFilterSheet(BuildContext context, ProviderFilter now, List<ProviderOption> services) =>
    showModalBottomSheet<ProviderFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _FilterSheet(now, services),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.now, this.services);
  final ProviderFilter now;
  final List<ProviderOption> services;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late int? _service = widget.now.serviceId;
  late ProviderVerification? _verification = widget.now.verification;
  late bool? _active = widget.now.active;

  /// One question; the first answer is "all" (null).
  Widget _group<T>(String title, String all, Map<T, String> options, T? chosen, ValueChanged<T?> onChosen) {
    Widget chip(String label, T? value) => ChoiceChip(
          label: Text(label),
          selected: chosen == value,
          showCheckmark: false,
          selectedColor: AppColors.primary,
          backgroundColor: Colors.white,
          side: BorderSide(color: chosen == value ? AppColors.primary : AppColors.border),
          labelStyle: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: chosen == value ? Colors.white : AppColors.slate700),
          onSelected: (_) => setState(() => onChosen(value)),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate500)),
          const SizedBox(height: 4),
          Wrap(spacing: 8, children: [chip(all, null), for (final o in options.entries) chip(o.value, o.key)]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Filter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                const SizedBox(height: 14),
                _group('Service', 'All Services', {for (final s in widget.services) s.id: s.name}, _service, (v) => _service = v),
                _group('Verification', 'All Verification', {for (final v in ProviderVerification.values) v: v.label}, _verification,
                    (v) => _verification = v),
                _group('Status', 'All Status', const {true: 'Active', false: 'Inactive'}, _active, (v) => _active = v),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, ProviderFilter(search: widget.now.search)),
                        child: const Text('Clear'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(
                          context,
                          ProviderFilter(search: widget.now.search, serviceId: _service, verification: _verification, active: _active),
                        ),
                        child: const Text('Show'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
