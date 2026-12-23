import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/presentation/widgets/order_status_grid.dart';
import '../../../orders/presentation/widgets/price_split.dart';
import '../../data/mock/inventory_mock.dart';
import '../../domain/entities/inventory_item.dart';

const List<String> _filters = ['All', 'In Stock', 'Low Stock', 'Out Of Stock'];

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String query = '';
  String filter = 'All';

  int _countOf(String status) => mockInventory.where((i) => i.status == status).length;

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final rows = mockInventory
        .where((i) => filter == 'All' || i.status == filter)
        .where((i) => q.isEmpty || i.name.toLowerCase().contains(q) || i.sku.toLowerCase().contains(q))
        .toList();

    return TkScaffold(
      title: 'Inventory Management',
      route: AppRoutes.inventory,
      isRoot: true,
      showCatalogueSwitches: true,
      body: Column(
        children: [
          // Sticky part: the four stock buttons (they filter the list) and the search.
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                StatusPillGrid(
                  labels: _filters.map((f) => f == 'All' ? 'Total Variants' : f).toList(),
                  icons: const [
                    Icons.layers_outlined,
                    Icons.check_circle_outline,
                    Icons.warning_amber_rounded,
                    Icons.remove_circle_outline,
                  ],
                  counts: [mockInventory.length, _countOf('In Stock'), _countOf('Low Stock'), _countOf('Out Of Stock')],
                  selected: _filters.indexOf(filter),
                  onChanged: (i) => setState(() => filter = _filters[i]),
                ),
                const SizedBox(height: 10),
                TkSearchField(
                  hint: 'Search by product name or SKU',
                  onChanged: (v) => setState(() => query = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 2, bottom: 24),
              children: [
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: TkEmptyState(message: 'No items match this filter\nTry another filter or view All'),
                  )
                else
                  for (final item in rows)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: _InventoryCard(item: item),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryCard extends StatelessWidget {
  const _InventoryCard({required this.item});
  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (item.status) {
      case 'In Stock':
        color = const Color(0xFF16A34A);
        break;
      case 'Low Stock':
        color = const Color(0xFFCA8A04);
        break;
      default:
        color = const Color(0xFFDC2626);
    }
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
              TkBadge(item.status, color: color),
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
          PriceSplit(youGet: item.youGet, selling: item.selling, charge: item.charge),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push(AppRoutes.productEditOf(item.productId)),
              child: const Text('Update Stock'),
            ),
          ),
        ],
      ),
    );
  }
}
