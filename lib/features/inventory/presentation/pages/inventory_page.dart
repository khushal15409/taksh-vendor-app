import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../domain/entities/inventory_item.dart';
import '../bloc/inventory_cubit.dart';

/// Stock of every variant: the same page as the vendor web panel's Inventory, live from the API.
class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<InventoryCubit>()..refresh(),
      child: const _InventoryView(),
    );
  }
}

class _InventoryView extends StatefulWidget {
  const _InventoryView();

  @override
  State<_InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<_InventoryView> {
  final _scroll = ScrollController();

  /// Same order as the count buttons; null = all variants.
  static const List<StockStatus?> _filters = [null, ...StockStatus.values];

  InventoryCubit get _cubit => context.read<InventoryCubit>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _cubit.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Stock is changed on the product form; the list is loaded again on the way back.
  Future<void> _updateStock(InventoryItem item) async {
    await context.push(AppRoutes.productEditOf(item.productId));
    if (mounted) _cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Inventory Management',
      route: AppRoutes.inventory,
      isRoot: true,
      body: BlocBuilder<InventoryCubit, InventoryState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: TkStickyCountsList(
            name: 'inventory',
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 24),
            // Count buttons double as the stock filter (first one shows all variants).
            counts: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: StatusPillGrid(
                columns: 2,
                labels: const ['Total Variants', 'In Stock', 'Low Stock', 'Out Of Stock'],
                icons: const [Icons.widgets_outlined, Icons.check_circle_outline, Icons.warning_amber_rounded, Icons.cancel_outlined],
                colors: const [AppColors.inventory, Color(0xFF16A34A), Color(0xFFCA8A04), Color(0xFFDC2626)],
                counts: [s.total, for (final status in StockStatus.values) s.counts[status] ?? 0],
                selected: _filters.indexOf(s.status),
                onChanged: (i) => _cubit.filter(_filters[i]),
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TkSearchBar(
                  hint: 'Search by product name or SKU',
                  onChanged: _cubit.search,
                  filterActive: s.sort != 0,
                  onFilter: () async {
                    final i = await showTkFilterSheet(context,
                        title: 'Sort stock', options: [for (final o in kInventorySorts) o.$2], selected: s.sort);
                    if (i != null && mounted) _cubit.sort(i);
                  },
                ),
              ),
              ..._rows(s),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _rows(InventoryState s) {
    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    if (s.loading && s.items.isEmpty) return const [spinner];
    if (s.error != null) {
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Column(
            children: [
              Text(s.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.slate500)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _cubit.refresh, child: const Text('Try again')),
            ],
          ),
        ),
      ];
    }
    if (s.items.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 24),
          child: TkEmptyState(message: 'No items found'),
        ),
      ];
    }
    return [
      for (final item in s.items)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: _InventoryCard(item: item, onUpdateStock: () => _updateStock(item)),
        ),
      if (s.loadingMore)
        spinner
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
    ];
  }
}

class _InventoryCard extends StatelessWidget {
  const _InventoryCard({required this.item, required this.onUpdateStock});
  final InventoryItem item;
  final VoidCallback onUpdateStock;

  @override
  Widget build(BuildContext context) {
    final color = switch (item.status) {
      StockStatus.inStock => const Color(0xFF16A34A),
      StockStatus.lowStock => const Color(0xFFCA8A04),
      StockStatus.outOfStock => const Color(0xFFDC2626),
    };
    final price = item.price;
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(item.name,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              ),
              const SizedBox(width: 8),
              TkBadge(item.status.label, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text('SKU ${item.sku}', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Stock Qty  ', style: TextStyle(fontSize: 12, color: AppColors.slate500)),
              Text('${item.qty}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            ],
          ),
          const SizedBox(height: 8),
          if (price == null)
            const Text('No price', style: TextStyle(fontSize: 13, color: AppColors.slate500))
          else ...[
            Text('You get ${rupees(price.youGet)}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.successDeep)),
            const SizedBox(height: 8),
            PriceColumns(
              selling: rupees(price.selling),
              charge: rupees(price.charge),
              customerPays: rupees(price.customer),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onUpdateStock,
              child: const Text('Update Stock'),
            ),
          ),
        ],
      ),
    );
  }
}
