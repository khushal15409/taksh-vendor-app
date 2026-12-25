import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/attribute_mock.dart';
import '../../domain/entities/product_attribute.dart';

class AttributesPage extends StatefulWidget {
  const AttributesPage({super.key});

  @override
  State<AttributesPage> createState() => _AttributesPageState();
}

class _AttributesPageState extends State<AttributesPage> {
  late List<ProductAttribute> _items;
  String _search = '';
  int _sort = 0;
  bool _contentVisible = true;

  @override
  void initState() {
    super.initState();
    _items = List<ProductAttribute>.of(mockAttributes);
  }

  List<ProductAttribute> get _visible {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((a) => a.name.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = [..._visible];
    if (_sort == 1)
      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    final searching = _search.trim().isNotEmpty;
    return TkScaffold(
      title: 'Attributes',
      route: AppRoutes.attributes,
      isRoot: true,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.attributeAdd),
        icon: const Icon(Icons.add),
        label: const Text('Add attribute'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        children: [
          TkListBreak(
            expanded: _contentVisible,
            tooltip: '${_contentVisible ? 'Hide' : 'Show'} attributes',
            onToggle: () => setState(() => _contentVisible = !_contentVisible),
          ),
          if (_contentVisible) ...[
            TkSearchBar(
              hint: 'Search attributes...',
              onChanged: (v) => setState(() => _search = v),
              filterActive: _sort != 0,
              onFilter: () async {
                final i = await showTkFilterSheet(
                  context,
                  title: 'Sort',
                  options: const ['Default', 'Name A to Z'],
                  selected: _sort,
                );
                if (i != null && mounted) setState(() => _sort = i);
              },
            ),
            if (items.isEmpty)
              TkEmptyState(
                message: searching
                    ? 'No attribute matches "${_search.trim()}". Try another name.'
                    : 'No attributes yet. Add the first one, for example Size or Colour.',
                icon: Icons.label_outline,
              )
            else
              for (final a in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _card(a),
                ),
          ],
        ],
      ),
    );
  }

  Widget _card(ProductAttribute a) {
    final shown = a.values.take(8).toList();
    final more = a.values.length - shown.length;
    return TkCard(
      onTap: () => context.push(AppRoutes.attributeEditOf(a.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  a.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.attributes,
                  ),
                ),
              ),
              _iconBtn(
                Icons.edit_outlined,
                AppColors.slate700,
                AppColors.borderSoft,
                () => context.push(AppRoutes.attributeEditOf(a.id)),
              ),
              const SizedBox(width: 8),
              _iconBtn(
                Icons.delete_outline,
                const Color(0xFFDC2626),
                const Color(0xFFFEE2E2),
                () => _confirmDelete(a),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (a.values.isEmpty)
                _chip('No values', const Color(0xFFF1F5F9), AppColors.slate500)
              else ...[
                for (final v in shown)
                  _chip(v.value, const Color(0xFFF1F5F9), AppColors.slate700),
                if (more > 0)
                  _chip('+$more more', Colors.white, AppColors.slate500),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (a.categories.isEmpty)
                _chip(
                  'All categories',
                  const Color(0xFFECFDF5),
                  const Color(0xFF047857),
                )
              else
                for (final c in a.categories)
                  _chip(c, const Color(0xFFEDE9FE), AppColors.attributes),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String t, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Text(
        t,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: fg),
      ),
    );
  }

  Widget _iconBtn(
    IconData icon,
    Color color,
    Color border,
    VoidCallback onTap,
  ) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: border),
        ),
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }

  void _confirmDelete(ProductAttribute a) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete attribute'),
        content: Text(
          'Delete the attribute "${a.name}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() => _items.removeWhere((x) => x.id == a.id));
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
