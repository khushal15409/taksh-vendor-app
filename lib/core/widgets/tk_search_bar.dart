import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The search row used under the count cards: blue filter button and, where a screen
/// has a second view, a list / grid button.
class TkSearchBar extends StatelessWidget {
  const TkSearchBar({
    super.key,
    required this.hint,
    required this.onChanged,
    required this.onFilter,
    this.controller,
    this.filterActive = false,
    this.gridView,
    this.onToggleView,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;
  final TextEditingController? controller;

  /// A filter other than the default is chosen.
  final bool filterActive;

  /// Null hides the view button.
  final bool? gridView;
  final VoidCallback? onToggleView;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c),
    );
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 42,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(fontSize: 13.5),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                hintText: hint,
                hintStyle: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.slate500,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                enabledBorder: b(AppColors.line),
                border: b(AppColors.line),
                focusedBorder: b(AppColors.primary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _button(
          tooltip: 'Filter',
          icon: Icons.filter_alt_outlined,
          color: AppColors.primary,
          fill: AppColors.primarySoft,
          onTap: onFilter,
          dot: filterActive,
        ),
        if (gridView != null) ...[
          const SizedBox(width: 8),
          _button(
            tooltip: gridView! ? 'List view' : 'Grid view',
            icon: gridView!
                ? Icons.view_agenda_outlined
                : Icons.grid_view_rounded,
            color: AppColors.slate700,
            fill: Colors.white,
            onTap: onToggleView!,
          ),
        ],
      ],
    );
  }

  Widget _button({
    required String tooltip,
    required IconData icon,
    required Color color,
    required Color fill,
    required VoidCallback onTap,
    bool dot = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.22)),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 22, color: color),
              if (dot)
                const Positioned(
                  right: 9,
                  top: 9,
                  child: CircleAvatar(
                    radius: 4,
                    backgroundColor: AppColors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet of choices behind the filter button. Returns the tapped index, or null if closed.
Future<int?> showTkFilterSheet(
  BuildContext context, {
  required String title,
  required List<String> options,
  int selected = -1,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.slate900,
              ),
            ),
          ),
          for (var i = 0; i < options.length; i++)
            ListTile(
              dense: true,
              title: Text(
                options[i],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: i == selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
              trailing: i == selected
                  ? const Icon(Icons.check, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, i),
            ),
        ],
      ),
    ),
  );
}
