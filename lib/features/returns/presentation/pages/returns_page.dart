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

  @override
  Widget build(BuildContext context) {
    final onTheWay = mockReturns.where((r) => !r.arrived).toList();
    final returned = mockReturns.where((r) => r.arrived).toList();
    final shown = tab == 0 ? onTheWay : returned;
    final charge = shown.fold<double>(0, (s, r) => s + r.returnCharge * r.qty);

    return TkScaffold(
      title: 'Return Orders',
      route: AppRoutes.returns,
      isRoot: true,
      showCatalogueSwitches: true,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Items a customer sent back, once admin has approved the return and the pickup has started.',
              style: TextStyle(fontSize: 13, color: AppColors.slate500),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                TkStatTile(label: 'Returns shown', value: '${shown.length}', icon: Icons.keyboard_return, color: AppColors.returns),
                TkStatTile(label: 'On the way', value: '${onTheWay.length}', icon: Icons.local_shipping_outlined, color: AppColors.info),
                TkStatTile(label: 'Back with you', value: '${returned.length}', icon: Icons.inventory_2_outlined, color: AppColors.success),
                TkStatTile(label: 'Return charge on these', value: rupees(charge), icon: Icons.currency_rupee, color: AppColors.danger),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TkTabPills(
            labels: const ['On the way', 'Returned'],
            selected: tab,
            onChanged: (i) => setState(() => tab = i),
            counts: [onTheWay.length, returned.length],
          ),
          const SizedBox(height: 8),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: TkEmptyState(
                message: tab == 1 ? 'Nothing here\nNo return has reached you yet.' : 'Nothing here\nNo return is on its way to you.',
              ),
            )
          else
            for (final r in shown)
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
