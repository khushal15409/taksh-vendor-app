import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/data/order_mappers.dart';
import '../../../dashboard/domain/entities/vendor_order.dart';
import '../bloc/orders_list_cubit.dart';
import '../widgets/money.dart';
import '../widgets/order_status_badge.dart';

/// The Orders page: the same module as the vendor web panel's Orders page, live from the API.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OrdersListCubit>()..start(),
      child: const _OrdersView(),
    );
  }
}

class _OrdersView extends StatefulWidget {
  const _OrdersView();

  @override
  State<_OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<_OrdersView> {
  final _scroll = ScrollController();

  static const List<String> _sorts = ['Newest first', 'Amount: high to low', 'Amount: low to high'];
  int _sort = 0;

  /// Sorts the orders loaded so far.
  List<VendorOrder> _sorted(List<VendorOrder> list) {
    if (_sort == 0) return list;
    return [...list]..sort((a, b) => _sort == 1 ? b.amount.compareTo(a.amount) : a.amount.compareTo(b.amount));
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        context.read<OrdersListCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrdersListCubit>();
    return TkScaffold(
      title: 'Orders',
      route: AppRoutes.orders,
      isRoot: true,
      body: BlocBuilder<OrdersListCubit, OrdersListState>(
        builder: (context, s) {
          final waiting = s.counts.of('received') + s.counts.of('accepted') + s.counts.of('ready');
          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StatusPillGrid(
                    columns: 2,
              labels: const ['Orders shown', 'You get', 'Waiting on you', 'Delivered'],
                    icons: const [Icons.assignment_outlined, Icons.currency_rupee, Icons.hourglass_empty, Icons.check_circle_outline],
                    colors: const [AppColors.orders, Color(0xFF16A34A), Color(0xFFCA8A04), Color(0xFF0D9488)],
                    counts: [s.total, rupees(s.youGet), waiting, s.counts.of('delivered')],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StatusPillGrid(
                    columns: 2,
                    labels: const ['Standard Delivery', 'Quick Delivery'],
                    icons: const [Icons.local_shipping_outlined, Icons.bolt],
                    colors: const [Color(0xFF7C3AED), Color(0xFFF97316)],
                    counts: [s.counts.standard, s.counts.quick],
                    selected: s.quick ? 1 : 0,
                    onChanged: (i) => cubit.setQuick(i == 1),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StatusPillGrid(
                    columns: 3,
                    labels: [for (final f in kOrderFilters) f.$2],
                    icons: const [
                      Icons.apps,
                      Icons.access_time,
                      Icons.check_circle_outline,
                      Icons.inventory_2_outlined,
                      Icons.send_outlined,
                      Icons.task_alt,
                      Icons.cancel_outlined,
                    ],
                    colors: const [
                      Color(0xFF2563EB),
                      Color(0xFFD97706),
                      Color(0xFF16A34A),
                      Color(0xFF9333EA),
                      Color(0xFF0EA5E9),
                      Color(0xFF0D9488),
                      Color(0xFFDC2626),
                    ],
                    counts: [for (final f in kOrderFilters) s.counts.of(f.$1)],
                    selected: kOrderFilters.indexWhere((f) => f.$1 == s.status),
                    onChanged: (i) => cubit.setStatus(kOrderFilters[i].$1),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TkSearchBar(
                    hint: 'Search orders',
                    onChanged: cubit.search,
                    filterActive: _sort != 0,
                    onFilter: () async {
                      final i = await showTkFilterSheet(context, title: 'Sort orders', options: _sorts, selected: _sort);
                      if (i != null && mounted) setState(() => _sort = i);
                    },
                  ),
                ),
                if (s.loading)
                  const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator()))
                else if (s.error != null && s.orders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                    child: Column(
                      children: [
                        Text(s.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.slate500)),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: cubit.refresh, child: const Text('Try again')),
                      ],
                    ),
                  )
                else if (s.orders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: TkEmptyState(
                      message: 'No orders found',
                    ),
                  )
                else ...[
                  for (final o in _sorted(s.orders))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                      child: _OrderCard(order: o),
                    ),
                  if (s.loadingMore)
                    const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final VendorOrder order;

  @override
  Widget build(BuildContext context) {
    final key = tabKey(order.status);
    final done = key == 'on_the_way' || key == 'delivered';
    final items = order.items;
    return TkCard(
      onTap: () => context.push(AppRoutes.orderDetailOf('${order.id}')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OrderThumb(url: order.imageUrl, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
 fit: BoxFit.scaleDown,
 alignment: Alignment.centerLeft,
 child: Text(order.number, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
 ),
              ),
              if (!done) OrderStatusBadge(key),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Placed ${order.createdAt}  |  ${order.deliveryLabel}  |  $items ${items == 1 ? 'item' : 'items'}',
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
          const SizedBox(height: 10),
          Text('You get ${rupees(order.amount)}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.successDeep)),
          const SizedBox(height: 8),
          PriceColumns(
            selling: rupees(order.selling),
            charge: rupees(order.charge),
            customerPays: rupees(order.selling + order.charge),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push(AppRoutes.orderDetailOf('${order.id}')),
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
