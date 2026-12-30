import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../core/di/injector.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/vendor_order.dart';
import '../bloc/orders_cubit.dart';
import '../widgets/order_action_sheets.dart';
import '../widgets/label_opener.dart';
import '../widgets/order_card.dart';
import '../widgets/terms_dialog.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const List<OrderStatus> _tabs = OrderStatus.values;

  static const List<String> _kinds = ['All delivery types', 'Standard', '30 min'];
  int _kind = 0;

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
      titleArt: ShopArt(width: MediaQuery.sizeOf(context).width < 360 ? 84 : 108),
      route: AppRoutes.dashboard,
      isRoot: true,
      body: Column(
        children: [
          // Sticky part: status tabs + search stay put while the orders scroll.
          Container(
            color: AppColors.background,
            child: Column(
              children: [
                TkStickyCounts(
                  name: 'dashboard',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: StatusPillGrid(
                  columns: 3,
                  labels: const ['Orders Received', 'Accepted', 'Ready to Ship', 'On the Way', 'Delivered', 'Cancelled'],
                  icons: const [
                    Icons.access_time,
                    Icons.check_circle_outline,
                    Icons.inventory_2_outlined,
                    Icons.send_outlined,
                    Icons.check_circle_outline,
                    Icons.cancel_outlined,
                  ],
                  colors: const [
                    Color(0xFFD97706),
                    Color(0xFF16A34A),
                    Color(0xFF9333EA),
                    Color(0xFF2563EB),
                    Color(0xFF0D9488),
                    Color(0xFFDC2626),
                  ],
                  counts: [for (final t in _tabs) st.countOf(t)],
                  selected: _tabs.indexOf(st.tab),
                  onChanged: (i) => _cubit.selectTab(_tabs[i]),
                ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TkSearchBar(
                  controller: _search,
                  hint: 'Search by order number',
                  onChanged: _cubit.search,
                  filterActive: _kind != 0,
                  onFilter: () async {
                    final i = await showTkFilterSheet(context, title: 'Delivery type', options: _kinds, selected: _kind);
                    if (i != null && mounted) setState(() => _kind = i);
                  },
                ),
                ),
                const SizedBox(height: 8),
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
    final orders = [
      for (final o in st.orders)
        if (_kind == 0 || o.isQuick == (_kind == 2)) o,
    ];
    if (orders.isEmpty && !st.hasMore) {
      return const [
        TkCard(
          padding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            children: [
              Icon(Icons.assignment_outlined, size: 48, color: Color(0xFFCBD5E1)),
              SizedBox(height: 12),
              Text('No orders found',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate700)),
            ],
          ),
        ),
      ];
    }
    return [
      for (final o in orders)
        OrderCard(
          key: ValueKey<int>(o.id),
          order: o,
          onAccept: () => _accept(o),
          onReject: () => _reject(o),
          onReady: () => _ready(o),
          onGetHelp: () => context.push(AppRoutes.ticketCreateFor(o.id)),
          onPrintLabel: () => printLabelWithToast(context, o.id),
        ),
      if (st.loadingMore)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5)),
        )
      // With the delivery filter on, the list can be too short to scroll, so offer the next page.
      else if (_kind != 0 && st.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
    ];
  }
}
