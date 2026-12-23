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

/// One order card of the dashboard order list: photo, order number and date, status pill, the green
/// "You get" strip, the three price columns, items / delivery type and the action buttons.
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

  static const Color _green = AppColors.successDeep;

  @override
  Widget build(BuildContext context) {
    final hideBadge = order.status == OrderStatus.onTheWay || order.status == OrderStatus.delivered;
    final pending = order.status == OrderStatus.received;
    final badgeColor = pending ? const Color(0xFFA16207) : orderStatusColor(order.status);
    final badgeBg = pending ? const Color(0xFFFEF3C7) : badgeColor.withValues(alpha: 0.12);
    final customer = order.selling + order.charge;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: const [BoxShadow(color: Color(0x140F172A), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _thumb(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(order.number,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                              ),
                              if (!hideBadge)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(20)),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(pending ? Icons.access_time : Icons.circle, size: pending ? 13 : 8, color: badgeColor),
                                      const SizedBox(width: 4),
                                      Text(order.status.badgeLabel,
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: badgeColor)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_outlined, size: 13, color: AppColors.slate500),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(order.createdAt,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(12)),
                            child: Row(
                              children: [
                                const Icon(Icons.account_balance_wallet_outlined, size: 17, color: _green),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text('You get ${inr(order.amount)}',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _green)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      _price('Selling Price', inr(order.selling), AppColors.slate900),
                      const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
                      _price('Taksh Charge', inr(order.charge), AppColors.slate900),
                      const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
                      _price('Customer Pays', inr(customer), _green),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: Color(0xFFEDF2F7)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.layers_outlined, size: 16, color: AppColors.slate500),
                    const SizedBox(width: 6),
                    Text('Items: ${order.items}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                    const Spacer(),
                    Icon(order.isQuick ? Icons.bolt : Icons.local_shipping_outlined, size: 16, color: AppColors.slate500),
                    const SizedBox(width: 6),
                    Text('${order.deliveryLabel} delivery',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                  ],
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

  Widget _thumb() {
    return Container(
      width: 72,
      height: 72,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.slateBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDF2F7)),
      ),
      child: order.thumb == null
          ? const Icon(Icons.shopping_bag_outlined, color: Color(0xFFCBD5E1), size: 30)
          : Image.network(
              order.thumb!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.shopping_bag_outlined, color: Color(0xFFCBD5E1), size: 30),
            ),
    );
  }

  Widget _price(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.slate500)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions() {
    switch (order.status) {
      case OrderStatus.received:
        return [
          Expanded(child: _pill('Accept', onAccept, Colors.white, _green, _green, icon: Icons.check)),
          const SizedBox(width: 12),
          Expanded(child: _pill('Reject', onReject, AppColors.danger, null, AppColors.danger, icon: Icons.close)),
        ];
      case OrderStatus.accepted:
        return [Expanded(child: _pill('Ready to Ship', onReady, Colors.white, AppColors.primary, AppColors.primary))];
      default:
        return [
          Expanded(child: _pill('Get help', onGetHelp, AppColors.slate700, null, AppColors.line)),
          if (!order.isQuick) ...[
            const SizedBox(width: 12),
            Expanded(child: _pill('Print label', onPrintLabel, AppColors.primaryDark, null, AppColors.primary)),
          ],
        ];
    }
  }

  /// Full-width rounded button: outlined by default, filled when [fill] is given.
  Widget _pill(String label, VoidCallback? onTap, Color textColor, Color? fill, Color border, {IconData? icon}) {
    final shape = StadiumBorder(side: BorderSide(color: border, width: 1.2));
    return Material(
      color: fill ?? Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, size: 18, color: textColor), const SizedBox(width: 6)],
              Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textColor)),
            ],
          ),
        ),
      ),
    );
  }
}
