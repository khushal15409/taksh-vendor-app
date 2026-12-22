import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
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

  String get _initials {
    final parts = order.customer.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hideBadge = order.status == OrderStatus.onTheWay || order.status == OrderStatus.delivered;
    final badgeColor = orderStatusColor(order.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 20, offset: Offset(0, 6))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status colour strip on the left edge.
                Container(width: 5, color: badgeColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.10),
                                shape: BoxShape.circle,
                              ),
                              child: Text(_initials,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: badgeColor)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(order.number,
                                      style: const TextStyle(
                                          fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                                  const SizedBox(height: 2),
                                  Text(order.customer,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.slate700)),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.schedule, size: 13, color: AppColors.slate500),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(order.createdAt,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(inr(order.amount),
                                    style: const TextStyle(
                                        fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.successDeep)),
                                if (!hideBadge) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
                                    ),
                                    child: Text(order.status.badgeLabel,
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: badgeColor)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _chip(Icons.shopping_bag_outlined,
                                '${order.items} ${order.items == 1 ? 'item' : 'items'}'),
                            const SizedBox(width: 8),
                            _chip(order.isQuick ? Icons.bolt : Icons.local_shipping_outlined,
                                '${order.deliveryLabel} Delivery',
                                tint: order.isQuick ? const Color(0xFFFFF7E6) : null,
                                fg: order.isQuick ? AppColors.primaryDark : null),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ..._actions(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text, {Color? tint, Color? fg}) {
    final color = fg ?? AppColors.slate700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: tint ?? const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color)),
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
