import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/vendor_order.dart';
import 'format.dart';

Color orderStatusColor(OrderStatus s) {
  switch (s) {
    case OrderStatus.received:
      return const Color(0xFFB45309);
    case OrderStatus.accepted:
      return const Color(0xFF1D4ED8);
    case OrderStatus.ready:
      return const Color(0xFF7E22CE);
    case OrderStatus.onTheWay:
      return const Color(0xFF1D4ED8);
    case OrderStatus.delivered:
      return const Color(0xFF15803D);
    case OrderStatus.cancelled:
      return const Color(0xFFB91C1C);
  }
}

/// One order card of the dashboard order list, with its action buttons.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.onAccept,
    required this.onReject,
    required this.onReady,
    required this.onGetHelp,
    required this.onPrintLabel,
  });

  final VendorOrder order;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onReady;
  final VoidCallback onGetHelp;
  final VoidCallback onPrintLabel;

  @override
  Widget build(BuildContext context) {
    final hideBadge = order.status == OrderStatus.onTheWay || order.status == OrderStatus.delivered;
    return TkCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.number,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    const SizedBox(height: 2),
                    Text(order.createdAt, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                  ],
                ),
              ),
              if (!hideBadge) TkBadge(order.status.badgeLabel, color: orderStatusColor(order.status)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(inr(order.amount),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${order.items} ${order.items == 1 ? 'item' : 'items'} \u00B7 ${order.customer}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TkBadge(order.deliveryLabel, color: order.isQuick ? AppColors.primaryDark : AppColors.slate500),
              const Spacer(),
              ..._actions(),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _actions() {
    switch (order.status) {
      case OrderStatus.received:
        return [
          _btn('Reject', onReject, bg: AppColors.dangerSoft, fg: AppColors.danger),
          const SizedBox(width: 8),
          _btn('Accept', onAccept, bg: AppColors.success, fg: Colors.white),
        ];
      case OrderStatus.accepted:
        return [_btn('Ready to Ship', onReady, bg: AppColors.primary, fg: Colors.white)];
      default:
        return [
          _btn('Get help', onGetHelp, bg: AppColors.slateBg, fg: AppColors.slate700),
          if (!order.isQuick) ...[
            const SizedBox(width: 8),
            _btn('Print label', onPrintLabel, bg: AppColors.primarySoft, fg: AppColors.primaryDark),
          ],
        ];
    }
  }

  Widget _btn(String label, VoidCallback onTap, {required Color bg, required Color fg}) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
        ),
      ),
    );
  }
}
