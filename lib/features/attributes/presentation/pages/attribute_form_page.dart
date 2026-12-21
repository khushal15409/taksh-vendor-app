import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/attribute_mock.dart';
import '../../domain/entities/product_attribute.dart';

class _ValueRow {
  _ValueRow({String text = '', this.locked = false, List<String>? cats})
      : controller = TextEditingController(text: text),
        categories = cats ?? <String>[];

  final TextEditingController controller;
  final bool locked;
  final List<String> categories;
}

class AttributeFormPage extends StatefulWidget {
  const AttributeFormPage({super.key, this.attributeId});

  final String? attributeId;

  @override
  State<AttributeFormPage> createState() => _AttributeFormPageState();
}

class _AttributeFormPageState extends State<AttributeFormPage> {
  final _name = TextEditingController();
  final List<_ValueRow> _rows = [];
  final List<String> _pickedCategories = [];
  bool _limit = false;
  String? _nameError;

  bool get _isEdit => widget.attributeId != null;

  @override
  void initState() {
    super.initState();
    ProductAttribute? existing;
    if (widget.attributeId != null) {
      for (final a in mockAttributes) {
        if (a.id == widget.attributeId) existing = a;
      }
    }
    if (existing != null) {
      _name.text = existing.name;
      _limit = existing.categories.isNotEmpty;
      _pickedCategories.addAll(existing.categories);
      for (final v in existing.values) {
        _rows.add(_ValueRow(text: v.value, locked: v.locked, cats: List<String>.of(v.categories)));
      }
    } else {
      _rows.add(_ValueRow());
    }
  }

  @override
  void dispose() {
    _name.dispose();
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = 'The attribute name is required.');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Attribute updated (demo)' : 'Attribute added (demo)')),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.attributes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: _isEdit ? 'Edit attribute' : 'Add attribute',
      route: AppRoutes.attributes,
      isRoot: false,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _head(Icons.sell_outlined, AppColors.attributes, 'Attribute', 'The name shoppers see, like Size or Colour.'),
          TkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TkTextField(label: 'Attribute name *', controller: _name, hint: 'e.g. Size', maxLength: 255),
                if (_nameError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(_nameError!, style: const TextStyle(fontSize: 12, color: AppColors.danger)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _head(Icons.format_list_bulleted, AppColors.success, 'Categories', 'Optional. Off means every category.'),
          TkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Limit this attribute to certain categories',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          SizedBox(height: 2),
                          Text('Leave this off and it is offered in every category.',
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    Switch(
                      value: _limit,
                      activeColor: AppColors.primary,
                      onChanged: (v) => setState(() => _limit = v),
                    ),
                  ],
                ),
                if (_limit) ...[
                  const SizedBox(height: 12),
                  const Text('Categories',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in mockAttributeCategories)
                        FilterChip(
                          label: Text(c),
                          selected: _pickedCategories.contains(c),
                          selectedColor: AppColors.primarySoft,
                          checkmarkColor: AppColors.primary,
                          onSelected: (on) => setState(() {
                            if (on) {
                              _pickedCategories.add(c);
                            } else {
                              _pickedCategories.remove(c);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Products then offer this attribute only in these categories.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          _head(
            Icons.list_alt,
            AppColors.primary,
            'Values',
            'The choices, like S, M, L.${_isEdit ? ' Each value can have its own categories (empty = all).' : ''}',
          ),
          TkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _rows.length; i++) _valueRow(i),
                const SizedBox(height: 4),
                TkButton('Add value', outlined: true, icon: Icons.add, onPressed: () => setState(() => _rows.add(_ValueRow()))),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TkButton('Cancel', outlined: true, onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.attributes);
                  }
                }),
              ),
              const SizedBox(width: 12),
              Expanded(child: TkButton(_isEdit ? 'Save changes' : 'Add attribute', onPressed: _save)),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _valueRow(int i) {
    final r = _rows[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: r.controller,
                  maxLength: 255,
                  decoration: InputDecoration(
                    hintText: 'e.g. Small',
                    counterText: '',
                    suffixIcon: r.locked ? const Icon(Icons.lock_outline, size: 18) : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: r.locked ? 'Used by products' : 'Remove value',
                onPressed: r.locked
                    ? null
                    : () => setState(() {
                          _rows.removeAt(i).controller.dispose();
                        }),
                icon: const Icon(Icons.close, color: AppColors.danger),
              ),
            ],
          ),
          if (r.locked)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Used by products, cannot be removed',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
          if (_isEdit)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () => _pickValueCategories(r),
                child: Text(
                  r.categories.isEmpty ? 'Categories: All categories (tap to change)' : 'Categories: ${r.categories.join(', ')}',
                  style: const TextStyle(fontSize: 12, color: AppColors.attributes, fontWeight: FontWeight.w500),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _pickValueCategories(_ValueRow r) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Categories for this value', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Empty means all categories.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in mockAttributeCategories)
                      FilterChip(
                        label: Text(c),
                        selected: r.categories.contains(c),
                        selectedColor: AppColors.primarySoft,
                        onSelected: (on) {
                          setSheet(() {
                            if (on) {
                              r.categories.add(c);
                            } else {
                              r.categories.remove(c);
                            }
                          });
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: TkButton('Done', onPressed: () => Navigator.of(ctx).pop())),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _head(IconData icon, Color color, String title, String sub) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
                Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
