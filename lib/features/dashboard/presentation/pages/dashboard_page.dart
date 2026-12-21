import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/dashboard_mock.dart';
import '../../domain/entities/vendor_order.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/order_card.dart';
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

  static const List<IconData> _tabIcons = <IconData>[
    Icons.schedule,
    Icons.check_circle_outline,
    Icons.inventory_2_outlined,
    Icons.send_outlined,
    Icons.check_circle_outline,
    Icons.cancel_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final selected = _tabs[_tab];
    final q = _query.trim().toLowerCase();
    final visible = _orders
        .where((o) => o.status == selected && (q.isEmpty || o.number.toLowerCase().contains(q)))
        .toList();

    return TkScaffold(
      title: 'Order Management',
      route: AppRoutes.dashboard,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _tabGrid(),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search by order number',
              hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
              prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF94A3B8)),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.borderSoft),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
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
        ],
      ),
    );
  }

  /// The web panel's status buttons: two per row, the active one is an orange gradient.
  Widget _tabGrid() {
    final rows = <Widget>[];
    for (var i = 0; i < _tabs.length; i += 2) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < _tabs.length ? 8 : 0),
          child: Row(
            children: [
              Expanded(child: _tabButton(i)),
              const SizedBox(width: 8),
              Expanded(child: i + 1 < _tabs.length ? _tabButton(i + 1) : const SizedBox()),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _tabButton(int i) {
    final on = i == _tab;
    final fg = on ? Colors.white : AppColors.slate700;
    return GestureDetector(
      onTap: () => setState(() => _tab = i),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: on
              ? const LinearGradient(colors: [AppColors.primary, AppColors.primaryDark])
              : null,
          color: on ? null : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? Colors.transparent : AppColors.borderSoft),
          boxShadow: [
            BoxShadow(
              color: on ? AppColors.primary.withValues(alpha: 0.35) : const Color(0x0F0F172A),
              blurRadius: on ? 14 : 4,
              offset: Offset(0, on ? 4 : 1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_tabIcons[i], size: 15, color: fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                _tabs[i].tabLabel,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              constraints: const BoxConstraints(minWidth: 20),
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? Colors.white : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_count(_tabs[i])}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: on ? AppColors.primary : AppColors.slate500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
