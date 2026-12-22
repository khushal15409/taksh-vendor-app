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
    return name.isEmpty ? 'Welcome' : 'Welcome, $name';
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
                  counts: [for (final t in _tabs) st.countOf(t)],
                  selected: _tabs.indexOf(st.tab),
                  onChanged: (i) => _cubit.selectTab(_tabs[i]),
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
                _searchField(st),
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
                  const SizedBox(height: 4),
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
          onPrintLabel: () => _toast('Label printing from the app is coming soon. Use the web panel for now.'),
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
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: _cubit.search,
            decoration: InputDecoration(
              hintText: 'Search by order number',
              hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
              prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.slate500),
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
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
        ),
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
    );
  }
}
