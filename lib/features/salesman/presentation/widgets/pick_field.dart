import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/provider_repository.dart';

/// A drop-down that looks like the app's text fields and opens a list with a search (a state has
/// hundreds of cities). The page keeps the value; [validator] reads it from there.
class PickField extends FormField<int> {
  PickField({
    super.key,
    required String hint,
    required List<ProviderOption> options,
    required int? value,
    required ValueChanged<int> onChanged,
    String label = '',
    bool required = false,
    bool loading = false,
    String? Function()? validator,
  }) : super(
          initialValue: value,
          validator: validator == null ? null : (_) => validator(),
          builder: (field) {
            final chosen = options.where((o) => o.id == value).firstOrNull;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label.isNotEmpty) ...[
                  Text.rich(
                    TextSpan(
                      text: label,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700),
                      children: [if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger))],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: loading
                      ? null
                      : () async {
                          FocusManager.instance.primaryFocus?.unfocus();
                          final id = await _pick(field.context, label.isEmpty ? hint : label, options, value);
                          if (id == null) return;
                          field.didChange(id);
                          onChanged(id);
                        },
                  child: InputDecorator(
                    isEmpty: chosen == null,
                    decoration: InputDecoration(
                      hintText: loading ? 'Loading…' : hint,
                      hintMaxLines: 1,
                      errorText: field.errorText,
                      errorMaxLines: 3,
                      suffixIcon: const Icon(Icons.keyboard_arrow_down, color: AppColors.slate500),
                    ),
                    child: chosen == null ? null : Text(chosen.name,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(field.context).textTheme.bodyLarge),
                  ),
                ),
              ],
            );
          },
        );
}

Future<int?> _pick(BuildContext context, String title, List<ProviderOption> options, int? selected) => showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _PickSheet(title, options, selected),
    );

class _PickSheet extends StatefulWidget {
  const _PickSheet(this.title, this.options, this.selected);
  final String title;
  final List<ProviderOption> options;
  final int? selected;

  @override
  State<_PickSheet> createState() => _PickSheetState();
}

class _PickSheetState extends State<_PickSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final shown = [for (final o in widget.options) if (o.name.toLowerCase().contains(q)) o];
    return Padding(
      // Keeps the list above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(widget.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
              ),
              if (widget.options.length > 8)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: TextField(
                    decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search, size: 20)),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Text('Nothing to choose.', style: TextStyle(fontSize: 14, color: AppColors.slate500)),
                ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: shown.length,
                  itemBuilder: (_, i) => ListTile(
                    dense: true,
                    title: Text(shown[i].name,
                        style: TextStyle(
                            fontSize: 14, fontWeight: shown[i].id == widget.selected ? FontWeight.w800 : FontWeight.w500)),
                    trailing: shown[i].id == widget.selected ? const Icon(Icons.check, color: AppColors.primary) : null,
                    onTap: () => Navigator.pop(context, shown[i].id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
