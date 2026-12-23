import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/price_columns.dart';
import '../../../../core/widgets/order_thumb.dart';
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

/// One order card of the dashboard order list: the same card as the vendor web panel's order cards
/// (number and date, status pill, "You get" box, delivery chip, action pills).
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
    final pending = order.status == OrderStatus.received;
    final badgeColor = pending ? const Color(0xFFA16207) : orderStatusColor(order.status);
    final badgeBg = pending ? const Color(0xFFFEF9C3) : badgeColor.withValues(alpha: 0.12);
    final customer = order.selling + order.charge;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderThumb(url: order.imageUrl),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
 fit: BoxFit.scaleDown,
 alignment: Alignment.centerLeft,
 child: Text(order.number,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
 ),
                          const SizedBox(height: 3),
                          Text(order.createdAt, style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                        ],
                      ),
                    ),
                    if (!hideBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(20)),
                        child: Text(order.status.badgeLabel,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: badgeColor)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                PriceColumns(selling: inr(order.selling), charge: inr(order.charge), customerPays: inr(customer)),
                const SizedBox(height: 10),
                // You get | delivery type | actions, on one line.
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('You get ${inr(order.amount)}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.successDeep)),
                      ),
                    ),
                    _divider(),
                    Text(order.deliveryLabel,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: order.isQuick ? const Color(0xFFC2410C) : const Color(0xFF5B21B6))),
                    _divider(),
                    ..._actions(MediaQuery.sizeOf(context).width < 370),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 22, margin: const EdgeInsets.symmetric(horizontal: 8), color: const Color(0xFFE2E8F0));

  List<Widget> _actions(bool narrow) {
    const gap = SizedBox(width: 8);
    switch (order.status) {
      case OrderStatus.received:
        return [
          _action(Icons.check, 'Accept', onAccept, AppColors.successDeep),
          gap,
          _action(Icons.close, 'Reject', onReject, AppColors.danger),
        ];
      case OrderStatus.accepted:
        // Shorter name on small phones, so the amount beside it stays readable.
        return [_pill(narrow ? 'Ready' : 'Ready to Ship', onReady, Colors.white, AppColors.primary, AppColors.primary)];
      default:
        return [
          _action(Icons.help_outline, 'Get help', onGetHelp, AppColors.slate700),
          if (!order.isQuick) ...[
            gap,
            _action(Icons.print_outlined, 'Print label', onPrintLabel, AppColors.primaryDark),
          ],
        ];
    }
  }

  /// Round icon button; the name shows on long press and to screen readers.
  Widget _action(IconData icon, String label, VoidCallback onTap, Color color) {
    return Tooltip(
      message: label,
      child: Material(
        color: color.withValues(alpha: 0.10),
        shape: CircleBorder(side: BorderSide(color: color.withValues(alpha: 0.55))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 19, color: color)),
        ),
      ),
    );
  }

  /// Small filled pill button.
  Widget _pill(String label, VoidCallback onTap, Color textColor, Color fill, Color border) {
    final shape = StadiumBorder(side: BorderSide(color: border, width: 1.2));
    return Material(
      color: fill,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textColor)),
        ),
      ),
    );
  }
}
