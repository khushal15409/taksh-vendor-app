import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../data/mock/returns_mock.dart';
import '../../domain/entities/return_order.dart';

class ReturnsPage extends StatefulWidget {
  const ReturnsPage({super.key});

  @override
  State<ReturnsPage> createState() => _ReturnsPageState();
}

class _ReturnsPageState extends State<ReturnsPage> {
  int tab = 0; // 0 = on the way, 1 = returned
  int sort = 0;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final onTheWay = mockReturns.where((r) => !r.arrived).toList();
    final returned = mockReturns.where((r) => r.arrived).toList();
    final shown = tab == 0 ? onTheWay : returned;
    final charge = shown.fold<double>(0, (s, r) => s + r.returnCharge * r.qty);
    final q = query.trim().toLowerCase();
    final list = shown.where((r) => r.orderNumber.toLowerCase().contains(q) || r.product.toLowerCase().contains(q)).toList();
    if (sort == 1) list.sort((a, b) => (b.returnCharge * b.qty).compareTo(a.returnCharge * a.qty));

    return TkScaffold(
      title: 'Return Orders',
      route: AppRoutes.returns,
      isRoot: true,
      body: TkStickyCountsList(
        name: 'returns',
        padding: const EdgeInsets.only(bottom: 24),
        // "On the way" and "Back with you" also switch the list below.
        counts: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StatusPillGrid(
              columns: 2,
              labels: const ['On the way', 'Back with you', 'Returns shown', 'Return charge on these'],
              icons: const [Icons.local_shipping_outlined, Icons.inventory_2_outlined, Icons.keyboard_return, Icons.currency_rupee],
              colors: const [AppColors.info, AppColors.success, AppColors.returns, AppColors.danger],
              counts: [onTheWay.length, returned.length, shown.length, rupees(charge)],
              selected: tab,
              onChanged: (i) {
                if (i < 2) setState(() => tab = i);
              },
            ),
          ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TkSearchBar(
              hint: 'Search by order or product',
              onChanged: (v) => setState(() => query = v),
              filterActive: sort != 0,
              onFilter: () async {
                final i = await showTkFilterSheet(context,
                    title: 'Sort returns', options: const ['Default', 'Return charge: high to low'], selected: sort);
                if (i != null && mounted) setState(() => sort = i);
              },
            ),
          ),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: TkEmptyState(
                message: 'No returns found',
              ),
            )
          else
            for (final r in list)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: _ReturnCard(item: r),
              ),
        ],
      ),
    );
  }
}

class _ReturnCard extends StatelessWidget {
  const _ReturnCard({required this.item});
  final ReturnOrder item;

  @override
  Widget build(BuildContext context) {
    final charged = item.returnCharge * item.qty;
    final reason = item.reason.isEmpty
        ? '-'
        : (item.reason.length > 45 ? '${item.reason.substring(0, 45)}...' : item.reason);
    return TkCard(
      onTap: () => context.push(AppRoutes.returnDetailOf(item.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const OrderThumb(size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Text(item.orderNumber,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              ),
              Text('Qty ${item.qty}', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
            ],
          ),
          const SizedBox(height: 4),
          Text(item.product, style: const TextStyle(fontSize: 13, color: AppColors.slate700)),
          const SizedBox(height: 8),
          Text('Reason: $reason', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          const SizedBox(height: 2),
          Text('Approved ${item.approvedDate}', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Text('Return charge', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate500)),
              ),
              Text(
                charged > 0 ? '-${rupees(charged)}' : '-',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push(AppRoutes.returnDetailOf(item.id)),
              child: const Text('View'),
            ),
          ),
        ],
      ),
    );
  }
}
