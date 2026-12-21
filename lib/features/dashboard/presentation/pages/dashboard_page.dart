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

  bool _storeOnline = true;
  bool _receiveOrders = true;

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
      showCatalogueSwitches: true,
      topExtra: _statusCard(),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          TkTabPills(
            labels: [for (final t in _tabs) t.tabLabel],
            counts: [for (final t in _tabs) _count(t)],
            selected: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _searchField()),
                const SizedBox(width: 10),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: const Icon(Icons.tune, size: 21, color: AppColors.slate700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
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
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text("You've reached the end of the list",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8))),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return TextField(
      controller: _search,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Search by order number',
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate500),
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        enabledBorder: b(AppColors.line),
        border: b(AppColors.line),
        focusedBorder: b(AppColors.primary),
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
    );
  }

  /// Card with the Store Online / Receive Orders switches and the prep-time row.
  Widget _statusCard() {
    Widget sw(String label, bool on, ValueChanged<bool> onChanged) {
      final color = on ? AppColors.successDeep : AppColors.danger;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => onChanged(!on),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 20,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
                  alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return TkCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              sw('Store Online', _storeOnline, (v) => setState(() => _storeOnline = v)),
              const SizedBox(width: 10),
              sw('Receive Orders', _receiveOrders, (v) => setState(() => _receiveOrders = v)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 20, color: AppColors.slate500),
              const SizedBox(width: 8),
              const Text('Prep. Time', style: TextStyle(fontSize: 13, color: AppColors.slate500)),
              const SizedBox(width: 8),
              const Text('30 min', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              const Spacer(),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(9)),
                child: const Icon(Icons.edit_outlined, size: 17, color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
