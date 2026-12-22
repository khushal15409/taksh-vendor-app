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
        boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 20, offset: Offset(0, 6))],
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.number,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.slate900)),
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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: const Color(0xFFF5F7FA), borderRadius: BorderRadius.circular(14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('You get ${inr(order.amount)}',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.successDeep)),
                          ),
                          _pill('${order.deliveryLabel} delivery', null, const Color(0xFF1E293B), null, const Color(0xFF475569)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.slate500),
                          children: [
                            TextSpan(text: 'Selling price ${inr(order.selling)} + Taksh charge ${inr(order.charge)} = Customer pays '),
                            TextSpan(
                              text: inr(customer),
                              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.slate900),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: _actions()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _actions() {
    switch (order.status) {
      case OrderStatus.received:
        return [
          Expanded(child: _pill('Accept', onAccept, AppColors.successDeep, null, AppColors.successDeep, wide: true)),
          const SizedBox(width: 12),
          Expanded(child: _pill('Reject', onReject, AppColors.danger, null, AppColors.danger, wide: true)),
        ];
      case OrderStatus.accepted:
        return [Expanded(child: _pill('Ready to Ship', onReady, Colors.white, AppColors.primary, AppColors.primary, wide: true))];
      default:
        return [
          Expanded(child: _pill('Get help', onGetHelp, AppColors.slate700, null, AppColors.line, wide: true)),
          if (!order.isQuick) ...[
            const SizedBox(width: 12),
            Expanded(child: _pill('Print label', onPrintLabel, AppColors.primaryDark, null, AppColors.primary, wide: true)),
          ],
        ];
    }
  }

  /// Small rounded pill: outlined by default, filled when [fill] is given. A null [onTap] is a plain label.
  Widget _pill(String label, VoidCallback? onTap, Color textColor, Color? fill, Color border, {bool wide = false}) {
    final shape = StadiumBorder(side: BorderSide(color: border, width: 1.2));
    return Material(
      color: fill ?? Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: wide ? 11 : 5),
          child: Center(
            widthFactor: wide ? null : 1,
            child: Text(label, style: TextStyle(fontSize: wide ? 14 : 12, fontWeight: FontWeight.w700, color: textColor)),
          ),
        ),
      ),
    );
  }
}
