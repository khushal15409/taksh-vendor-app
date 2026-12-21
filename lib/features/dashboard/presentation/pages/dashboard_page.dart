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
    Icons.view_in_ar_outlined,
    Icons.verified_user_outlined,
    Icons.local_shipping_outlined,
    Icons.play_arrow_outlined,
    Icons.check_circle_outline,
    Icons.cancel_outlined,
  ];

  /// Icon-set colours: orange, green, purple, blue, green, red.
  static const List<Color> _tabIconColors = <Color>[
    Color(0xFFF97316),
    Color(0xFF16A34A),
    Color(0xFF9333EA),
    Color(0xFF2563EB),
    Color(0xFF16A34A),
    Color(0xFFEF2D2D),
  ];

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
            icons: _tabIcons,
            iconColors: _tabIconColors,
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
                  width: 50,
                  height: 50,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x140F172A), blurRadius: 10, offset: Offset(0, 3))],
                  ),
                  child: const Icon(Icons.tune, size: 22, color: AppColors.slate900),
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
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide(color: c),
        );
    return TextField(
      controller: _search,
      onChanged: (v) => setState(() => _query = v),
      decoration: InputDecoration(
        hintText: 'Search by order number',
        hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        prefixIcon: const Icon(Icons.search, size: 22, color: AppColors.slate700),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: b(Colors.transparent),
        border: b(Colors.transparent),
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

  /// Card with the Store Online / Receive Orders switches and the prep-time chip.
  Widget _statusCard() {
    Widget sw(String label, bool on, ValueChanged<bool> onChanged) {
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(!on),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 24,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: on ? AppColors.successDeep : AppColors.danger,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: on ? AppColors.successDeep : AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x1A0F172A), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          sw('Store Online', _storeOnline, (v) => setState(() => _storeOnline = v)),
          sw('Receive Orders', _receiveOrders, (v) => setState(() => _receiveOrders = v)),
          Container(width: 1, height: 34, color: AppColors.borderSoft),
          const SizedBox(width: 10),
          const Icon(Icons.calendar_today_outlined, size: 22, color: AppColors.slate900),
          const SizedBox(width: 6),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('30 min', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.slate900)),
              Text('Prep. Time', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
            ],
          ),
          const SizedBox(width: 8),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.edit, size: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
