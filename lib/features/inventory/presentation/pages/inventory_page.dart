import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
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
  int sort = 0;
  String filter = 'All';

  int _countOf(String status) => mockInventory.where((i) => i.status == status).length;

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final rows = mockInventory
        .where((i) => filter == 'All' || i.status == filter)
        .where((i) => q.isEmpty || i.name.toLowerCase().contains(q) || i.sku.toLowerCase().contains(q))
        .toList();
    if (sort != 0) rows.sort((a, b) => sort == 1 ? a.qty.compareTo(b.qty) : b.qty.compareTo(a.qty));

    return TkScaffold(
      title: 'Inventory Management',
      route: AppRoutes.inventory,
      isRoot: true,
      body: TkStickyCountsList(
        name: 'inventory',
        padding: const EdgeInsets.only(bottom: 24),
        // Count buttons double as the stock filter (first one shows all variants).
        counts: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StatusPillGrid(
              columns: 2,
              labels: const ['Total Variants', 'In Stock', 'Low Stock', 'Out Of Stock'],
              icons: const [Icons.widgets_outlined, Icons.check_circle_outline, Icons.warning_amber_rounded, Icons.cancel_outlined],
              colors: const [AppColors.inventory, Color(0xFF16A34A), Color(0xFFCA8A04), Color(0xFFDC2626)],
              counts: [mockInventory.length, _countOf('In Stock'), _countOf('Low Stock'), _countOf('Out Of Stock')],
              selected: _filters.indexOf(filter),
              onChanged: (i) => setState(() => filter = _filters[i]),
            ),
          ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TkSearchBar(
              hint: 'Search by product name or SKU',
              onChanged: (v) => setState(() => query = v),
              filterActive: sort != 0,
              onFilter: () async {
                final i = await showTkFilterSheet(context,
                    title: 'Sort stock', options: const ['Default', 'Quantity: low to high', 'Quantity: high to low'], selected: sort);
                if (i != null && mounted) setState(() => sort = i);
              },
            ),
          ),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: TkEmptyState(message: 'No items found'),
            )
          else
            for (final item in rows)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: _InventoryCard(item: item),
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
          Text('You get ${rupees(item.youGet)}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.successDeep)),
          const SizedBox(height: 8),
          PriceColumns(
            selling: rupees(item.selling),
            charge: rupees(item.charge),
            customerPays: rupees(item.selling + item.charge),
          ),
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
