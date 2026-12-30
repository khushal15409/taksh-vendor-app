import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/product_attribute.dart';
import '../bloc/attributes_cubit.dart';

/// Size, colour, weight and the like: the same list as the vendor web panel's Attributes page.
class AttributesPage extends StatelessWidget {
  const AttributesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AttributesCubit>()..refresh(),
      child: const _AttributesView(),
    );
  }
}

class _AttributesView extends StatefulWidget {
  const _AttributesView();

  @override
  State<_AttributesView> createState() => _AttributesViewState();
}

class _AttributesViewState extends State<_AttributesView> {
  final _scroll = ScrollController();
  bool _contentVisible = true;
  bool _deleting = false;

  AttributesCubit get _cubit => context.read<AttributesCubit>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        _cubit.loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// Opens the add / edit form and reloads the list when something was saved.
  Future<void> _open(String route) async {
    final saved = await context.push<bool>(route);
    if (saved == true && mounted) _cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Attributes',
      route: AppRoutes.attributes,
      isRoot: true,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _open(AppRoutes.attributeAdd),
        icon: const Icon(Icons.add),
        label: const Text('Add attribute'),
      ),
      body: BlocBuilder<AttributesCubit, AttributesState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
            children: [
              TkListBreak(
                expanded: _contentVisible,
                tooltip: '${_contentVisible ? 'Hide' : 'Show'} attributes',
                onToggle: () =>
                    setState(() => _contentVisible = !_contentVisible),
              ),
              if (_contentVisible) ...[
                TkSearchBar(
                  hint: 'Search attributes...',
                  onChanged: _cubit.search,
                  filterActive: s.descending,
                  onFilter: () async {
                    final i = await showTkFilterSheet(
                      context,
                      title: 'Sort',
                      options: const ['Name A to Z', 'Name Z to A'],
                      selected: s.descending ? 1 : 0,
                    );
                    if (i != null && mounted) _cubit.sort(descending: i == 1);
                  },
                ),
                const SizedBox(height: 10),
                ..._results(s),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _results(AttributesState s) {
    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    if (s.loading && s.items.isEmpty) return const [spinner];
    if (s.error != null) {
      return [
        const SizedBox(height: 14),
        Text(
          s.error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.slate500),
        ),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton(
            onPressed: _cubit.refresh,
            child: const Text('Try again'),
          ),
        ),
      ];
    }
    final query = s.query.trim();
    if (s.items.isEmpty) {
      return [
        TkEmptyState(
          message: query.isNotEmpty
              ? 'No attribute matches "$query". Try another name.'
              : 'No attributes yet. Add the first one, for example Size or Colour.',
          icon: Icons.label_outline,
        ),
      ];
    }
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          '${s.total} ${s.total == 1 ? 'attribute' : 'attributes'}',
          style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
        ),
      ),
      for (final a in s.items)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: _card(a)),
      if (s.loadingMore)
        spinner
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(
          child: TextButton(
            onPressed: _cubit.loadMore,
            child: const Text('Load more'),
          ),
        ),
    ];
  }

  Widget _card(ProductAttribute a) {
    final more = a.valuesCount - a.values.length;
    return TkCard(
      onTap: () => _open(AppRoutes.attributeEditOf(a.id)),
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
                () => _open(AppRoutes.attributeEditOf(a.id)),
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
                for (final v in a.values)
                  _chip(v, const Color(0xFFF1F5F9), AppColors.slate700),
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

  Future<void> _confirmDelete(ProductAttribute a) async {
    if (_deleting) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete attribute'),
        content: Text(
          'Delete the attribute "${a.name}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    _deleting = true;
    final result = await _cubit.delete(a);
    _deleting = false;
    if (mounted) _toast(result.message);
  }
}
