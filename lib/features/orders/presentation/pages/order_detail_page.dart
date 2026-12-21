import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/orders_mock.dart';
import '../../domain/entities/order.dart';
import '../widgets/money.dart';
import '../widgets/order_status_badge.dart';
import '../widgets/price_split.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final order = findOrder(orderId);
    if (order == null) {
      return const TkScaffold(
        title: 'Order',
        route: AppRoutes.orders,
        isRoot: false,
        body: TkEmptyState(message: 'This order could not be found.'),
      );
    }
    return TkScaffold(
      title: 'Order ${order.number}',
      route: AppRoutes.orders,
      isRoot: false,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Placed ${order.placedAt}',
            style: const TextStyle(fontSize: 13, color: AppColors.slate500),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push(AppRoutes.ticketCreate),
                  icon: const Icon(Icons.help_outline, size: 18),
                  label: const Text('Get help'),
                ),
              ),
              if (order.hasLabel) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Shipping label downloaded')),
                    ),
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print label'),
                  ),
                ),
              ],
            ],
          ),
          if (order.status == 'cancelled' || order.returnCharge > 0) ...[
            const SizedBox(height: 14),
            _ReturnedBanner(order: order),
          ],
          const SizedBox(height: 16),
          const TkSectionTitle('Order summary'),
          TkCard(
            child: Column(
              children: [
                _kv('Status', child: Align(alignment: Alignment.centerLeft, child: OrderStatusBadge(order.status))),
                const Divider(height: 22),
                _kv('Delivery', text: order.deliveryLabel),
                const Divider(height: 22),
                _kv('Delivered on', text: order.deliveredOn ?? 'Not yet'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const TkSectionTitle('Items'),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ItemCard(item: item, deliveredOn: order.deliveredOn),
            ),
          const SizedBox(height: 6),
          const TkSectionTitle('What you get, and what was cut'),
          _MoneyCard(order: order),
          if (order.courier != null) ...[
            const SizedBox(height: 16),
            const TkSectionTitle('Courier and tracking'),
            TkCard(
              child: Column(
                children: [
                  _kv('Courier', text: order.courier ?? ''),
                  const Divider(height: 22),
                  _kv('Tracking ID', text: order.trackingId ?? '-'),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const TkSectionTitle('Progress'),
          TkCard(child: _Timeline(steps: order.timeline)),
        ],
      ),
    );
  }

  static Widget _kv(String label, {String? text, Widget? child}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate500)),
        ),
        Expanded(
          child: child ??
              Text(text ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
        ),
      ],
    );
  }
}

class _ReturnedBanner extends StatelessWidget {
  const _ReturnedBanner({required this.order});
  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    final cancelled = order.status == 'cancelled';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            cancelled ? 'This order was cancelled' : 'This order came back',
            style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFB91C1C)),
          ),
          const SizedBox(height: 4),
          Text(
            order.returnCharge > 0
                ? 'The return charge of ${rupees(order.returnCharge)} is taken off what you get for it.'
                : 'No return charge was recorded on this order, so nothing is taken off.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF991B1B)),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, this.deliveredOn});
  final OrderItem item;
  final String? deliveredOn;

  @override
  Widget build(BuildContext context) {
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          if (item.options.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(item.options, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              _meta('SKU', item.sku),
              _meta('Qty', '${item.qty}'),
              _meta('Cut', item.cut > 0 ? '-${rupees(item.cut)}' : '-'),
              _meta('Return window', '${item.returnDays} days'),
            ],
          ),
          const SizedBox(height: 10),
          PriceSplit(youGet: item.youGet, selling: item.selling, charge: item.charge),
        ],
      ),
    );
  }

  Widget _meta(String k, String v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(k.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.slate500)),
        const SizedBox(height: 2),
        Text(v, style: const TextStyle(fontSize: 13, color: AppColors.slate900)),
      ],
    );
  }
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.order});
  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    final cuts = <List<Object>>[
      ['Commission', order.commission],
      ['GST held back', order.vendorGst],
      ['TCS', order.tcs],
      ['TDS', order.tds],
      ['Payment gateway charge', order.gateway],
    ];
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PriceSplit(youGet: order.youGet, selling: order.selling, charge: order.takshCharge),
          const Divider(height: 24),
          _line('Selling price of your items', rupees(order.selling), bold: true),
          for (final c in cuts)
            _line(
              c[0] as String,
              (c[1] as double) > 0 ? '-${rupees(c[1] as double)}' : '-',
              color: (c[1] as double) > 0 ? AppColors.danger : AppColors.slate500,
            ),
          const Divider(height: 20),
          _line('You get for this order', rupees(order.youGet), bold: true, color: const Color(0xFF16A34A)),
          if (order.returnCharge > 0) ...[
            _line('Return charge, because the order came back', '-${rupees(order.returnCharge)}', color: AppColors.danger),
            _line('Paid to you after the return', rupees(order.payout), bold: true),
          ],
          const SizedBox(height: 10),
          Text(
            'These are the numbers the order was placed with. Changing the product later only affects new orders. '
            'The Taksh charge of ${rupees(order.takshCharge)} is added on top of the selling price and paid by the customer, so it never comes out of your share.',
            style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false, Color color = AppColors.slate700}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, color: AppColors.slate700),
            ),
          ),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.steps});
  final List<TrackingStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: steps[i].done ? AppColors.success : Colors.white,
                      border: Border.all(color: steps[i].done ? AppColors.success : AppColors.border, width: 2),
                    ),
                  ),
                  if (i != steps.length - 1)
                    Container(width: 2, height: 34, color: AppColors.borderSoft),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      steps[i].label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: steps[i].done ? AppColors.slate900 : AppColors.slate500,
                      ),
                    ),
                    Text(steps[i].at, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
