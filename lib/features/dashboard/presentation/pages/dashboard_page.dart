import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/dashboard_mock.dart';
import '../../domain/entities/vendor_order.dart';
import '../widgets/format.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/order_card.dart';
import '../widgets/sales_analytics.dart';
import '../widgets/terms_dialog.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const List<OrderStatus> _tabs = OrderStatus.values;

  late List<VendorOrder> _orders;
  final TextEditingController _search = TextEditingController();
  int _tab = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _orders = List<VendorOrder>.of(kMockOrders);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showVendorTermsOnce(context);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int _count(OrderStatus s) => _orders.where((o) => o.status == s).length;

  void _setStatus(VendorOrder o, OrderStatus s) {
    setState(() {
      final i = _orders.indexWhere((x) => x.id == o.id);
      if (i >= 0) _orders[i] = _orders[i].copyWith(status: s);
    });
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _accept(VendorOrder o) {
    _setStatus(o, OrderStatus.accepted);
    _toast('Order ${o.number} accepted.');
  }

  void _reject(VendorOrder o) {
    showRejectOrderSheet(context, o, (reason) {
      _setStatus(o, OrderStatus.cancelled);
      _toast('Order ${o.number} rejected.');
    });
  }

  void _ready(VendorOrder o) {
    if (o.isQuick) {
      showQuickReadyDialog(context, () {
        _setStatus(o, OrderStatus.ready);
        _toast('Order marked ready to ship.');
      });
    } else {
      showReadyToShipSheet(context, o, (printLabel) {
        _setStatus(o, OrderStatus.ready);
        _toast(printLabel ? 'Order marked ready to ship. Label sent to print.' : 'Order marked ready to ship.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _tabs[_tab];
    final q = _query.trim().toLowerCase();
    final visible = _orders
        .where((o) => o.status == selected && (q.isEmpty || o.number.toLowerCase().contains(q)))
        .toList();
    final recent = _orders.take(4).toList();

    return TkScaffold(
      title: 'Dashboard',
      route: AppRoutes.dashboard,
      isRoot: true,
      showCatalogueSwitches: true,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: _pad([
          _metrics(),
          const SizedBox(height: 20),
          const TkSectionTitle('Order Management'),
          const SizedBox(height: 10),
          TkTabPills(
            labels: [for (final t in _tabs) t.tabLabel],
            counts: [for (final t in _tabs) _count(t)],
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search by order number',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 14),
          if (visible.isEmpty)
            const TkCard(
              padding: EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  Icon(Icons.assignment_outlined, size: 48, color: Color(0xFFCBD5E1)),
                  SizedBox(height: 12),
                  Text('No orders found',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                  SizedBox(height: 4),
                  Text("You don't have any orders in this category",
                      style: TextStyle(fontSize: 12, color: AppColors.slate500)),
                ],
              ),
            )
          else ...[
            for (final o in visible)
              OrderCard(
                key: ValueKey<int>(o.id),
                order: o,
                onAccept: () => _accept(o),
                onReject: () => _reject(o),
                onReady: () => _ready(o),
                onGetHelp: () => showOrderHelpSheet(context, o),
                onPrintLabel: () => _toast('Label for ${o.number} sent to print.'),
              ),
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text("You've reached the end of the list",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8))),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const TkSectionTitle('Sales Analytics'),
          const SizedBox(height: 10),
          const SalesAnalytics(),
          const SizedBox(height: 20),
          TkSectionTitle(
            'Recent Orders',
            trailing: TextButton(onPressed: () => context.go(AppRoutes.orders), child: const Text('View all')),
          ),
          const SizedBox(height: 6),
          for (final o in recent) _recentTile(o),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }

  /// TkTabPills already carries its own 16px side padding; everything else gets it here.
  List<Widget> _pad(List<Widget> items) {
    return [
      for (final w in items)
        w is TkTabPills ? w : Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: w),
    ];
  }

  Widget _metrics() {
    final rows = <Widget>[];
    for (var i = 0; i < kMockMetrics.length; i += 2) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _metricTile(kMockMetrics[i], i)),
              const SizedBox(width: 10),
              Expanded(child: _metricTile(kMockMetrics[i + 1], i + 1)),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _metricTile(DashMetric m, int i) {
    const icons = <IconData>[
      Icons.inventory_2_outlined,
      Icons.inventory_2_outlined,
      Icons.schedule,
      Icons.check_circle_outline,
      Icons.currency_rupee,
      Icons.account_balance_wallet_outlined,
    ];
    return TkStatTile(
      label: m.label,
      value: m.value,
      icon: icons[i % icons.length],
      color: m.teal ? AppColors.kpi : const Color(0xFF4F46E5),
      caption: '${m.change} this month',
    );
  }

  Widget _recentTile(VendorOrder o) {
    return TkCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(AppRoutes.orderDetailOf(o.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.number,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                const SizedBox(height: 2),
                Text('${o.customer} \u00B7 ${o.createdAt}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(inr(o.amount, decimals: 0),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.slate900)),
              const SizedBox(height: 4),
              TkBadge(o.status.badgeLabel, color: orderStatusColor(o.status)),
            ],
          ),
        ],
      ),
    );
  }
}
