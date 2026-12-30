import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/product_attribute.dart';

/// Search and tick categories. Answers with the ticked ids, or null when closed without "Done".
Future<List<int>?> showCategoryPicker(
  BuildContext context, {
  required String title,
  required String subtitle,
  required List<AttributeCategory> categories,
  required List<int> selected,
}) {
  return showModalBottomSheet<List<int>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _CategoryPicker(title: title, subtitle: subtitle, categories: categories, selected: selected),
  );
}

class _CategoryPicker extends StatefulWidget {
  const _CategoryPicker({required this.title, required this.subtitle, required this.categories, required this.selected});
  final String title;
  final String subtitle;
  final List<AttributeCategory> categories;
  final List<int> selected;

  @override
  State<_CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<_CategoryPicker> {
  late final Set<int> _picked = {...widget.selected};
  late final Map<int, String> _names = {for (final c in widget.categories) c.id: c.name};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final c in widget.categories)
        if (q.isEmpty || c.name.toLowerCase().contains(q)) c,
    ];
    return Padding(
      // Keeps the list and "Done" above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(widget.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(hintText: 'Search categories', prefixIcon: Icon(Icons.search, size: 20)),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: shown.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(child: Text('No category found', style: TextStyle(color: AppColors.textMuted))),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: shown.length,
                          itemBuilder: (_, i) => _tile(shown[i]),
                        ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TkButton(
                    _picked.isEmpty ? 'Done' : 'Done (${_picked.length})',
                    onPressed: () => Navigator.of(context).pop([
                      for (final c in widget.categories)
                        if (_picked.contains(c.id)) c.id,
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile(AttributeCategory c) {
    final parent = _names[c.parentId];
    return CheckboxListTile(
      value: _picked.contains(c.id),
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: AppColors.primary,
      title: Text(c.name, style: const TextStyle(fontSize: 14)),
      subtitle: parent == null ? null : Text('in $parent', style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
      onChanged: (on) => setState(() => on == true ? _picked.add(c.id) : _picked.remove(c.id)),
    );
  }
}
