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
    final badgeColor = orderStatusColor(order.status);
    return TkCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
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
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 15, color: AppColors.slate500),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(order.createdAt,
                              style: const TextStyle(fontSize: 13, color: AppColors.slate700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!hideBadge)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: order.status == OrderStatus.received
                        ? const Color(0xFFFFF3C4)
                        : badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.schedule, size: 15, color: badgeColor),
                      const SizedBox(width: 5),
                      Text(order.status.badgeLabel,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: badgeColor)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSoft),
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined, size: 30, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(inr(order.amount),
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.successDeep)),
                      const SizedBox(height: 2),
                      Text('${order.items} ${order.items == 1 ? 'item' : 'items'} \u00B7 ${order.customer}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.slate700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderSoft),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(order.isQuick ? Icons.bolt : Icons.local_shipping_outlined,
                    size: 18, color: AppColors.slate900),
                const SizedBox(width: 6),
                Text('${order.deliveryLabel} Delivery',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ..._actions(),
        ],
      ),
    );
  }

  List<Widget> _actions() {
    switch (order.status) {
      case OrderStatus.received:
        return [
          Row(
            children: [
              Expanded(child: _pill('Reject', onReject, color: AppColors.danger, icon: Icons.cancel_outlined)),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _pill('Accept', onAccept, color: AppColors.successDeep, icon: Icons.check_circle),
              ),
            ],
          ),
        ];
      case OrderStatus.accepted:
        return [_pill('Ready to Ship', onReady, color: AppColors.primary, filled: true)];
      default:
        return [
          Row(
            children: [
              Expanded(child: _pill('Get help', onGetHelp, color: AppColors.slate700)),
              if (!order.isQuick) ...[
                const SizedBox(width: 10),
                Expanded(child: _pill('Print label', onPrintLabel, color: AppColors.primaryDark)),
              ],
            ],
          ),
        ];
    }
  }

  /// Full-width pill button: outlined (default) or filled.
  Widget _pill(String label, VoidCallback onTap,
      {required Color color, IconData? icon, bool filled = false}) {
    return Material(
      color: filled ? color : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: color, width: 1.8)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: color), const SizedBox(width: 8)],
              Text(label,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: filled ? Colors.white : color)),
            ],
          ),
        ),
      ),
    );
  }
}
