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
  const OrdersPage({super.key, this.initialStatus});

  /// Status filter to open with (the KPI Dashboard links here); null = all.
  final String? initialStatus;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<OrdersListCubit>()..start(status: initialStatus),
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

  static const List<String> _sorts = [
    'Newest first',
    'Amount: high to low',
    'Amount: low to high',
  ];
  int _sort = 0;

  /// Sorts the orders loaded so far.
  List<VendorOrder> _sorted(List<VendorOrder> list) {
    if (_sort == 0) return list;
    return [...list]..sort(
      (a, b) => _sort == 1
          ? b.amount.compareTo(a.amount)
          : a.amount.compareTo(b.amount),
    );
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

  /// The earnings card leads, followed by the same status filters and delivery tabs.
  Widget _counts(OrdersListState s, OrdersListCubit cubit) {
    const icons = <IconData>[
      Icons.apps,
      Icons.access_time,
      Icons.check_circle_outline,
      Icons.inventory_2_outlined,
      Icons.send_outlined,
      Icons.task_alt,
      Icons.cancel_outlined,
    ];
    Widget filterRow(int from, int to) => Row(
      children: [
        for (var i = from; i < to; i++) ...[
          if (i > from) const SizedBox(width: 6),
          Expanded(
            child: _filterButton(
              label: kOrderFilters[i].$2,
              count: s.counts.of(kOrderFilters[i].$1),
              icon: icons[i],
              on: s.status == kOrderFilters[i].$1,
              onTap: () => cubit.setStatus(kOrderFilters[i].$1),
            ),
          ),
        ],
      ],
    );
    return Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.go(AppRoutes.wallet),
            borderRadius: BorderRadius.circular(20),
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFFE8F6FF), Color(0xFF8BD7F7)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFB8E4FB)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'You get',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rupees(s.youGet),
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: AppColors.slate900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chevron_right,
                      color: AppColors.slate700,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            children: [
              filterRow(0, 4),
              const SizedBox(height: 6),
              filterRow(4, kOrderFilters.length),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _deliveryTab(
                'Standard Delivery',
                s.counts.standard,
                Icons.local_shipping_outlined,
                !s.quick,
                () => cubit.setQuick(false),
              ),
            ),
            Expanded(
              child: _deliveryTab(
                'Quick Delivery',
                s.counts.quick,
                Icons.bolt,
                s.quick,
                () => cubit.setQuick(true),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// A tappable status filter: white with an orange icon; solid orange when chosen.
  Widget _filterButton({
    required String label,
    required int count,
    required IconData icon,
    required bool on,
    required VoidCallback onTap,
  }) {
    final text = on ? Colors.white : AppColors.slate900;
    final radius = BorderRadius.circular(11);
    return Semantics(
      selected: on,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: 44,
          decoration: BoxDecoration(
            color: on ? null : Colors.white,
            gradient: on
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF45A9E6), AppColors.primary],
                  )
                : null,
            borderRadius: radius,
            border: Border.all(
              color: on
                  ? AppColors.primary
                  : AppColors.primary.withValues(alpha: 0.22),
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 15,
                          color: on ? Colors.white : AppColors.primaryDark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: text,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One of the two delivery tabs: the chosen one is orange with an underline.
  Widget _deliveryTab(
    String label,
    int count,
    IconData icon,
    bool on,
    VoidCallback onTap,
  ) {
    final color = on ? AppColors.primaryDark : AppColors.slate500;
    return Semantics(
      selected: on,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: on ? AppColors.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 5),
                Text(
                  '$label ($count)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: on ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: TkStickyCountsList(
              name: 'orders',
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 16),
              counts: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _counts(s, cubit),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TkSearchBar(
                    hint: 'Search orders',
                    onChanged: cubit.search,
                    filterActive: _sort != 0,
                    onFilter: () async {
                      final i = await showTkFilterSheet(
                        context,
                        title: 'Sort orders',
                        options: _sorts,
                        selected: _sort,
                      );
                      if (i != null && mounted) setState(() => _sort = i);
                    },
                  ),
                ),
                if (s.loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (s.error != null && s.orders.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                    child: Column(
                      children: [
                        Text(
                          s.error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.slate500),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: cubit.refresh,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                else if (s.orders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: TkEmptyState(message: 'No orders found'),
                  )
                else ...[
                  for (final o in _sorted(s.orders))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                      child: _OrderCard(order: o),
                    ),
                  if (s.loadingMore)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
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
                  child: Text(
                    order.number,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate900,
                    ),
                  ),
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
          Text(
            'You get ${rupees(order.amount)}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.successDeep,
            ),
          ),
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
                  onPressed: () =>
                      context.push(AppRoutes.orderDetailOf('${order.id}')),
                  child: const Text('View'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push(AppRoutes.ticketCreateFor(order.id)),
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
