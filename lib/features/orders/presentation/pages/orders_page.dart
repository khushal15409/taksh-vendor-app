import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/presentation/widgets/order_status_grid.dart';
import '../../data/mock/orders_mock.dart';
import '../../domain/entities/order.dart';
import '../widgets/money.dart';
import '../widgets/order_status_badge.dart';
import '../widgets/price_split.dart';

const List<String> _statusKeys = [
  'all',
  'received',
  'accepted',
  'ready',
  'on_the_way',
  'delivered',
  'cancelled',
];
const List<String> _statusLabels = [
  'All',
  'Received',
  'Accepted',
  'Ready to Ship',
  'On the Way',
  'Delivered',
  'Cancelled',
];

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  bool quickTab = false;
  int statusIndex = 0;
  String query = '';

  List<OrderEntity> get _inTab => mockOrders.where((o) => o.isQuick == quickTab).toList();

  int _count(String key) {
    final list = _inTab;
    if (key == 'all') return list.length;
    return list.where((o) => o.status == key).length;
  }

  @override
  Widget build(BuildContext context) {
    final key = _statusKeys[statusIndex];
    final q = query.trim().toLowerCase();
    final shown = _inTab
        .where((o) => key == 'all' || o.status == key)
        .where((o) => q.isEmpty || o.number.toLowerCase().contains(q))
        .toList();
    final earned = shown.fold<double>(0, (s, o) => s + o.youGet);
    final waiting = _count('received') + _count('accepted') + _count('ready');
    final standardCount = mockOrders.where((o) => !o.isQuick).length;
    final quickCount = mockOrders.where((o) => o.isQuick).length;

    return TkScaffold(
      title: 'Orders',
      route: AppRoutes.orders,
      isRoot: true,
      showCatalogueSwitches: true,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Every order placed for your products, and what each one settles to you.',
              style: TextStyle(fontSize: 13, color: AppColors.slate500),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                TkStatTile(label: 'Orders shown', value: '${shown.length}', icon: Icons.assignment_outlined, color: AppColors.orders),
                TkStatTile(label: 'You get', value: rupees(earned), icon: Icons.currency_rupee, color: const Color(0xFF16A34A)),
                TkStatTile(label: 'Waiting on you', value: '$waiting', icon: Icons.hourglass_empty, color: const Color(0xFFCA8A04)),
                TkStatTile(label: 'Delivered', value: '${_count('delivered')}', icon: Icons.check_circle_outline, color: const Color(0xFF16A34A)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.slateBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Row(
                children: [
                  Expanded(child: _segment('Standard Delivery', standardCount, !quickTab, () => setState(() => quickTab = false))),
                  Expanded(child: _segment('Quick Delivery', quickCount, quickTab, () => setState(() => quickTab = true))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OrderStatusGrid(
              columns: 4,
              labels: _statusLabels,
              selected: statusIndex,
              onChanged: (i) => setState(() => statusIndex = i),
              counts: [for (final k in _statusKeys) _count(k)],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TkSearchField(
              hint: 'Search orders',
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: TkEmptyState(
                message: 'Nothing in this tab\nTry another status, or the other delivery type.',
              ),
            )
          else
            for (final o in shown)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: _OrderCard(order: o),
              ),
        ],
      ),
    );
  }

  Widget _segment(String label, int count, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: on ? AppColors.primary : Colors.transparent),
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: on ? AppColors.primary : AppColors.slate500,
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    final done = order.status == 'on_the_way' || order.status == 'delivered';
    return TkCard(
      onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.number,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900),
                ),
              ),
              if (!done) OrderStatusBadge(order.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Placed ${order.placedDate}  |  ${order.deliveryLabel}  |  ${order.itemsCount} ${order.itemsCount == 1 ? 'item' : 'items'}',
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
          const SizedBox(height: 10),
          PriceSplit(youGet: order.youGet, selling: order.selling, charge: order.takshCharge),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push(AppRoutes.orderDetailOf(order.id)),
                  child: const Text('View'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push(AppRoutes.ticketCreate),
                  child: const Text('Help'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
