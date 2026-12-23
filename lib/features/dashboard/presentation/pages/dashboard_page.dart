import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../core/di/injector.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/vendor_order.dart';
import '../bloc/orders_cubit.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/label_opener.dart';
import '../widgets/order_filter_sheet.dart';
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

  late final OrdersCubit _cubit;
  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _cubit = sl<OrdersCubit>()..start();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _cubit.loadMore();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showVendorTermsOnce(context);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _cubit.close();
    super.dispose();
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

  /// Shows a "please wait" box while [work] runs, then the result as a message.
  Future<void> _run(Future<String?> Function() work, String okMessage) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
    );
    final err = await work();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    _toast(err ?? okMessage);
  }

  void _accept(VendorOrder o) {
    _confirm(
      title: 'Accept this order?',
      message: 'Order ${o.number} will be moved to Accepted.',
      yesLabel: 'Yes, accept',
      color: AppColors.successDeep,
      onYes: () => _run(() => _cubit.accept(o), 'Order ${o.number} accepted.'),
    );
  }

  void _reject(VendorOrder o) {
    _confirm(
      title: 'Reject this order?',
      message: 'You will be asked for a reason next. Order ${o.number} will be cancelled.',
      yesLabel: 'Yes, reject',
      color: AppColors.danger,
      onYes: () => showRejectOrderSheet(context, o, (reason) {
        _run(() => _cubit.reject(o), 'Order ${o.number} rejected.');
      }),
    );
  }

  void _ready(VendorOrder o) {
    if (o.isQuick) {
      showQuickReadyDialog(context, () {
        _run(() => _cubit.readyToShip(o), 'Order marked ready to ship.');
      });
    } else {
      showReadyToShipSheet(context, o, (input) {
        _run(
          () => _cubit.readyToShip(o, imagePaths: input.imagePaths, qr: input.qr),
          input.printLabel ? 'Order marked ready to ship. Label sent to print.' : 'Order marked ready to ship.',
        );
      });
    }
  }

  /// "Welcome, <name>" for the signed-in vendor (just "Welcome" until the name is known).
  String _welcomeTitle(BuildContext context) {
    final name = context.watch<AuthBloc>().state.session?.displayName.trim() ?? '';
    return name.isEmpty ? 'Welcome \u{1F44B}' : 'Welcome, $name \u{1F44B}';
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OrdersCubit>.value(
      value: _cubit,
      child: BlocBuilder<OrdersCubit, OrdersState>(builder: _buildPage),
    );
  }

  Widget _buildPage(BuildContext context, OrdersState st) {
    return TkScaffold(
      title: _welcomeTitle(context),
      subtitle: 'Manage your orders and grow your business',
      art: const ShopArt(size: 58),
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
                StatusPillGrid(
                  rowSizes: const [4, 2],
                  labels: const ['Received', 'Accepted', 'Ready to Ship', 'On the Way', 'Delivered', 'Cancelled'],
                  icons: const [
                    Icons.access_time,
                    Icons.check_circle_outline,
                    Icons.inventory_2_outlined,
                    Icons.send_outlined,
                    Icons.check_circle_outline,
                    Icons.cancel_outlined,
                  ],
                  counts: [for (final t in _tabs) st.countOf(t)],
                  selected: _tabs.indexOf(st.tab),
                  onChanged: (i) => _cubit.selectTab(_tabs[i]),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _searchField(st)),
                    const SizedBox(width: 10),
                    _filterButton(st),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _cubit.refresh,
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  _sectionHeading(st),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(children: _listChildren(st)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _listChildren(OrdersState st) {
    if (st.loading && st.orders.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (st.error != null && st.orders.isEmpty) {
      return [
        TkCard(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          child: Column(
            children: [
              const Icon(Icons.cloud_off_outlined, size: 44, color: Color(0xFFCBD5E1)),
              const SizedBox(height: 12),
              Text(st.error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: AppColors.slate700)),
              const SizedBox(height: 14),
              OutlinedButton.icon(onPressed: _cubit.refresh, icon: const Icon(Icons.refresh, size: 18), label: const Text('Try again')),
            ],
          ),
        ),
      ];
    }
    if (st.orders.isEmpty) {
      return const [
        TkCard(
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
        ),
      ];
    }
    return [
      for (final o in st.orders)
        OrderCard(
          key: ValueKey<int>(o.id),
          order: o,
          onAccept: () => _accept(o),
          onReject: () => _reject(o),
          onReady: () => _ready(o),
          onGetHelp: () => showOrderHelpSheet(context, o),
          onPrintLabel: () => printLabelWithToast(context, o.id),
        ),
      if (st.loadingMore)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5)),
        )
      else if (!st.hasMore)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text("You've reached the end of the list",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8))),
        ),
    ];
  }

  Widget _searchField(OrdersState st) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c),
        );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: TextField(
        controller: _search,
        onChanged: _cubit.search,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          hintText: 'Search by order number',
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
          prefixIcon: const Icon(Icons.search, size: 22, color: AppColors.slate500),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: b(AppColors.line),
          border: b(AppColors.line),
          focusedBorder: b(AppColors.primary),
          suffixIcon: st.query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _search.clear();
                    _cubit.search('');
                  },
                ),
        ),
      ),
    );
  }

  /// Green funnel button beside the search; a dot shows that a filter is on.
  Widget _filterButton(OrdersState st) {
    return GestureDetector(
      onTap: () => _openFilters(st),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBBF7D0)),
              boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 12, offset: Offset(0, 4))],
            ),
            child: const Icon(Icons.filter_alt_outlined, color: AppColors.successDeep),
          ),
          if (st.filtered)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// "Pending Orders (10)" style heading with the orange bar.
  Widget _sectionHeading(OrdersState st) {
    const names = {
      OrderStatus.received: 'Pending Orders',
      OrderStatus.accepted: 'Accepted Orders',
      OrderStatus.ready: 'Ready to Ship',
      OrderStatus.onTheWay: 'On the Way',
      OrderStatus.delivered: 'Delivered Orders',
      OrderStatus.cancelled: 'Cancelled Orders',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Row(
        children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text('${names[st.tab]} (${st.countOf(st.tab)})',
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.slate900)),
        ],
      ),
    );
  }

  Future<void> _openFilters(OrdersState st) async {
    final r = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => OrderFilterSheet(delivery: st.delivery, date: st.date, sort: st.sort),
    );
    if (r != null) _cubit.applyFilters(delivery: r[0], date: r[1], sort: r[2]);
  }
}
