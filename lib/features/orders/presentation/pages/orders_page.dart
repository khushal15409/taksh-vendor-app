import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/data/order_mappers.dart';
import '../../../dashboard/domain/entities/vendor_order.dart';
import '../../../dashboard/presentation/widgets/order_status_grid.dart';
import '../bloc/orders_list_cubit.dart';
import '../widgets/money.dart';
import '../widgets/order_status_badge.dart';
import '../widgets/price_split.dart';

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
      showCatalogueSwitches: true,
      body: BlocBuilder<OrdersListCubit, OrdersListState>(
        builder: (context, s) {
          final waiting = s.counts.of('received') + s.counts.of('accepted') + s.counts.of('ready');
          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 3.1,
                    children: [
                      _SummaryTile(label: 'Orders shown', value: '${s.total}', icon: Icons.assignment_outlined, color: AppColors.orders),
                      _SummaryTile(label: 'You get', value: rupees(s.youGet), icon: Icons.currency_rupee, color: const Color(0xFF16A34A)),
                      _SummaryTile(label: 'Waiting on you', value: '$waiting', icon: Icons.hourglass_empty, color: const Color(0xFFCA8A04)),
                      _SummaryTile(label: 'Delivered', value: '${s.counts.of('delivered')}', icon: Icons.check_circle_outline, color: const Color(0xFF16A34A)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.slateBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSoft),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _segment('Standard Delivery', s.counts.standard, !s.quick, () => cubit.setQuick(false))),
                        Expanded(child: _segment('Quick Delivery', s.counts.quick, s.quick, () => cubit.setQuick(true))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: StatusPillGrid(
                    rowSizes: const [4, 3],
                    labels: [for (final f in kOrderFilters) f.$2],
                    icons: const [],
                    selected: kOrderFilters.indexWhere((f) => f.$1 == s.status),
                    onChanged: (i) => cubit.setStatus(kOrderFilters[i].$1),
                    counts: [for (final f in kOrderFilters) s.counts.of(f.$1)],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: TkSearchField(hint: 'Search orders', onChanged: cubit.search),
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
                      message: 'Nothing in this tab\nTry another status, or the other delivery type.',
                    ),
                  )
                else ...[
                  for (final o in s.orders)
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

  Widget _segment(String label, int count, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: on ? AppColors.primary : Colors.transparent),
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: on ? AppColors.primary : AppColors.slate500,
          ),
        ),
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
              Expanded(
                child: Text(
                  order.number,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900),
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
          PriceSplit(youGet: order.amount, selling: order.selling, charge: order.charge),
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

/// Compact figure tile for the top of the Orders page: icon, value and label in one row.
class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0A0F172A), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          IconTile(icon: icon, color: color, size: 30),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.slate500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
