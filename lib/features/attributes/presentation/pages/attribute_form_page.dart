import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/repositories/attributes_repository.dart';
import '../../domain/entities/product_attribute.dart';
import '../widgets/category_picker_sheet.dart';

class _ValueRow {
  _ValueRow({
    this.id,
    String text = '',
    this.locked = false,
    this.categoryIds = const [],
  }) : controller = TextEditingController(text: text);

  /// Null for a value that is not saved yet.
  final int? id;
  final TextEditingController controller;
  final bool locked;
  List<int> categoryIds;
  String? error;
}

/// Add or edit an attribute, with the same rules as the vendor web panel. Pops `true` once saved.
class AttributeFormPage extends StatefulWidget {
  const AttributeFormPage({super.key, this.attributeId});

  final String? attributeId;

  @override
  State<AttributeFormPage> createState() => _AttributeFormPageState();
}

class _AttributeFormPageState extends State<AttributeFormPage> {
  final _repo = sl<AttributesRepository>();
  final _name = TextEditingController();
  final List<_ValueRow> _rows = [];

  /// Saved values taken off the form; the server keeps any that products use.
  final List<int> _removed = [];
  List<AttributeCategory> _categories = const [];
  Map<int, String> _categoryNames = const {};
  List<int> _pickedCategories = const [];
  bool _limit = false;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _nameError;

  bool get _isEdit => widget.attributeId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    for (final r in _rows) {
      r.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final r = await _repo.form(id: widget.attributeId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      r.fold((f) => _loadError = f.message, (d) {
        _categories = d.categories;
        _categoryNames = {for (final c in d.categories) c.id: c.name};
        _name.text = d.name;
        _pickedCategories = d.categoryIds;
        _limit = d.categoryIds.isNotEmpty;
        for (final v in d.values) {
          _rows.add(
            _ValueRow(
              id: v.id,
              text: v.value,
              locked: v.locked,
              categoryIds: v.categoryIds,
            ),
          );
        }
        if (!_isEdit) _rows.add(_ValueRow());
      });
    });
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _close({bool saved = false}) {
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go(AppRoutes.attributes);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _nameError = _name.text.trim().isEmpty
          ? 'Attribute name is required.'
          : null;
      for (final r in _rows) {
        // A new row left blank is skipped; a saved value has to keep some text.
        r.error = r.id != null && r.controller.text.trim().isEmpty
            ? 'A value cannot be empty. Remove it instead.'
            : null;
      }
    });
    if (_nameError != null || _rows.any((r) => r.error != null)) {
      _toast(_nameError ?? 'A value cannot be empty. Remove it instead.');
      return;
    }

    final saved = _rows.where((r) => r.id != null);
    final draft = AttributeDraft(
      name: _name.text.trim(),
      limitToCategories: _limit,
      categoryIds: _limit ? _pickedCategories : const [],
      existing: {for (final r in saved) r.id!: r.controller.text.trim()},
      valueCategories: {for (final r in saved) r.id!: r.categoryIds},
      removed: _removed,
      newValues: [
        for (final r in _rows)
          if (r.id == null && r.controller.text.trim().isNotEmpty)
            r.controller.text.trim(),
      ],
    );
    setState(() => _saving = true);
    final result = await _repo.save(draft, id: widget.attributeId);
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() {
          _saving = false;
          if (f is ValidationFailure) _nameError = f.fieldErrors['name'];
        });
        _toast(f.message);
      },
      (message) {
        _toast(message);
        _close(saved: true);
      },
    );
  }

  Future<void> _pickCategories() async {
    final ids = await showCategoryPicker(
      context,
      title: 'Categories',
      subtitle: 'Products then offer this attribute only in these categories.',
      categories: _categories,
      selected: _pickedCategories,
    );
    if (ids != null && mounted) setState(() => _pickedCategories = ids);
  }

  Future<void> _pickValueCategories(_ValueRow r) async {
    final ids = await showCategoryPicker(
      context,
      title: 'Categories for this value',
      subtitle: 'Empty means all categories.',
      categories: _categories,
      selected: r.categoryIds,
    );
    if (ids != null && mounted) setState(() => r.categoryIds = ids);
  }

  String _namesOf(List<int> ids) =>
      [for (final id in ids) _categoryNames[id] ?? '#$id'].join(', ');

  void _removeRow(_ValueRow r) {
    setState(() {
      _rows.remove(r);
      if (r.id != null) _removed.add(r.id!);
    });
    // The field still uses the controller until this frame is drawn.
    WidgetsBinding.instance.addPostFrameCallback((_) => r.controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: _isEdit ? 'Edit attribute' : 'Add attribute',
      route: AppRoutes.attributes,
      isRoot: false,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _loadError != null
          ? _failed()
          : _form(),
    );
  }

  Widget _failed() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.slate500),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }

  Widget _form() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _head(
          Icons.sell_outlined,
          AppColors.attributes,
          'Attribute',
          'The name shoppers see, like Size or Colour.',
        ),
        TkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TkTextField(
                label: 'Attribute name *',
                controller: _name,
                hint: 'e.g. Size',
                maxLength: 255,
              ),
              if (_nameError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _nameError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _head(
          Icons.format_list_bulleted,
          AppColors.success,
          'Categories',
          'Optional. Off means every category.',
        ),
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
                        Text(
                          'Limit this attribute to certain categories',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Leave this off and it is offered in every category.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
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
                const Text(
                  'Categories',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final id in _pickedCategories)
                      InputChip(
                        label: Text(_categoryNames[id] ?? '#$id'),
                        backgroundColor: AppColors.primarySoft,
                        onDeleted: () => setState(
                          () =>
                              _pickedCategories = [..._pickedCategories]
                                ..remove(id),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: _pickCategories,
                      icon: const Icon(Icons.search, size: 18),
                      label: Text(
                        _pickedCategories.isEmpty
                            ? 'Search and pick categories'
                            : 'Change',
                      ),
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
              for (final r in _rows) _valueRow(r),
              const SizedBox(height: 4),
              TkButton(
                'Add value',
                outlined: true,
                icon: Icons.add,
                onPressed: () => setState(() => _rows.add(_ValueRow())),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: TkButton('Cancel', outlined: true, onPressed: _close),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TkButton(
                _saving
                    ? 'Saving...'
                    : (_isEdit ? 'Save changes' : 'Add attribute'),
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _valueRow(_ValueRow r) {
    return Padding(
      key: ObjectKey(r),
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
                    errorText: r.error,
                    suffixIcon: r.locked
                        ? const Icon(Icons.lock_outline, size: 18)
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: r.locked ? 'Used by products' : 'Remove value',
                onPressed: r.locked ? null : () => _removeRow(r),
                icon: Icon(
                  Icons.close,
                  color: r.locked ? const Color(0xFFCBD5E1) : AppColors.danger,
                ),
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
          // Like the web form: a value gets its own categories once it is saved.
          if (r.id != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () => _pickValueCategories(r),
                child: Text(
                  r.categoryIds.isEmpty
                      ? 'Categories: All categories (tap to change)'
                      : 'Categories: ${_namesOf(r.categoryIds)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.attributes,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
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
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
