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
      padding: const EdgeInsets.all(16),
      onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.receipt_long_outlined, size: 20, color: badgeColor),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.number,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.slate500),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(order.createdAt,
                              style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!hideBadge)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
                  ),
                  child: Text(order.status.badgeLabel,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: badgeColor)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.borderHeader),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.slateBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderHeader),
            ),
            child: Row(
              children: [
                const IconTile(icon: Icons.shopping_bag_outlined, color: AppColors.primary, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(inr(order.amount),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.successDeep)),
                      const SizedBox(height: 2),
                      Text('${order.items} ${order.items == 1 ? 'item' : 'items'} \u00B7 ${order.customer}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(order.isQuick ? Icons.bolt : Icons.local_shipping_outlined,
                    size: 16, color: AppColors.slate700),
                const SizedBox(width: 6),
                Text('${order.deliveryLabel} Delivery',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.slate700)),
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
              Expanded(child: _pill('Reject', onReject, color: AppColors.danger, icon: Icons.close)),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _pill('Accept', onAccept, color: AppColors.successDeep, icon: Icons.check_circle_outline, filled: true),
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

  /// Full-width action button: outlined (default) or filled. Rounded rectangle, like the web panel's buttons.
  Widget _pill(String label, VoidCallback onTap,
      {required Color color, IconData? icon, bool filled = false}) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: color, width: 1.2),
    );
    return Material(
      color: filled ? color : Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: filled ? Colors.white : color), const SizedBox(width: 6)],
              Text(label,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: filled ? Colors.white : color)),
            ],
          ),
        ),
      ),
    );
  }
}
