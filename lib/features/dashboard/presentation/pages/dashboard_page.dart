import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/mock/dashboard_mock.dart';
import '../../domain/entities/vendor_order.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/order_card.dart';
import '../widgets/order_status_grid.dart';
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

  /// Asks "are you sure?" first; [onYes] runs only when the vendor confirms.
  Future<void> _confirm({
    required String title,
    required String message,
    required String yesLabel,
    required Color color,
    required VoidCallback onYes,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(message, style: const TextStyle(fontSize: 14, color: AppColors.slate700)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, go back')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yesLabel),
          ),
        ],
      ),
    );
    if (ok == true && mounted) onYes();
  }

  void _accept(VendorOrder o) {
    _confirm(
      title: 'Accept this order?',
      message: 'Order ${o.number} will be moved to Accepted.',
      yesLabel: 'Yes, accept',
      color: AppColors.successDeep,
      onYes: () {
        _setStatus(o, OrderStatus.accepted);
        _toast('Order ${o.number} accepted.');
      },
    );
  }

  void _reject(VendorOrder o) {
    _confirm(
      title: 'Reject this order?',
      message: 'You will be asked for a reason next. Order ${o.number} will be cancelled.',
      yesLabel: 'Yes, reject',
      color: AppColors.danger,
      onYes: () => showRejectOrderSheet(context, o, (reason) {
        _setStatus(o, OrderStatus.cancelled);
        _toast('Order ${o.number} rejected.');
      }),
    );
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


  /// "Welcome, <name>" for the signed-in vendor (just "Welcome" until the name is known).
  String _welcomeTitle(BuildContext context) {
    final name = context.watch<AuthBloc>().state.session?.displayName.trim() ?? '';
    return name.isEmpty ? 'Welcome' : 'Welcome, $name';
  }

  @override
  Widget build(BuildContext context) {
    final selected = _tabs[_tab];
    final q = _query.trim().toLowerCase();
    final visible = _orders
        .where((o) => o.status == selected && (q.isEmpty || o.number.toLowerCase().contains(q)))
        .toList();

    return TkScaffold(
      title: _welcomeTitle(context),
      route: AppRoutes.dashboard,
      isRoot: true,
      showCatalogueSwitches: true,
      body: Column(
        children: [
          // Sticky part: status tabs + search stay put while the orders scroll.
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                OrderStatusGrid(
                  labels: [for (final t in _tabs) t.tabLabel],
                  counts: [for (final t in _tabs) _count(t)],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                  icons: const [
                    Icons.notifications_active_outlined,
                    Icons.check_circle_outline,
                    Icons.inventory_2_outlined,
                    Icons.local_shipping_outlined,
                    Icons.task_alt,
                    Icons.cancel_outlined,
                  ],
                  colors: [for (final t in _tabs) orderStatusColor(t)],
                ),
                const SizedBox(height: 10),
                Row(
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
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
          const SizedBox(height: 4),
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
}
