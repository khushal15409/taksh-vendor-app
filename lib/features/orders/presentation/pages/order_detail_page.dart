import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/presentation/widgets/order_status_grid.dart';
import '../../../dashboard/data/repositories/orders_repository.dart';
import '../../domain/entities/order.dart';
import '../widgets/money.dart';
import '../widgets/order_status_badge.dart';

const Color _green = Color(0xFF16A34A);

Color _statusColor(String s) {
  switch (s) {
    case 'received':
      return const Color(0xFFB45309);
    case 'accepted':
    case 'on_the_way':
      return const Color(0xFF1D4ED8);
    case 'ready':
      return const Color(0xFF4338CA);
    case 'delivered':
      return _green;
    default:
      return const Color(0xFFB91C1C);
  }
}

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  OrderEntity? _order;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final r = await sl<OrdersRepository>().detail(widget.orderId);
    if (!mounted) return;
    r.fold(
      (f) => setState(() {
        _loading = false;
        _error = f.message;
      }),
      (o) => setState(() {
        _loading = false;
        _order = o;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    if (order == null) {
      return TkScaffold(
        title: 'Order details',
        route: AppRoutes.orders,
        isRoot: false,
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 44, color: Color(0xFFCBD5E1)),
                      const SizedBox(height: 12),
                      Text(_error ?? 'This order could not be found.',
                          textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: AppColors.slate700)),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh, size: 18), label: const Text('Try again')),
                    ],
                  ),
                ),
              ),
      );
    }
    return TkScaffold(
      title: 'Order details',
      route: AppRoutes.orders,
      isRoot: false,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _HeroCard(order: order),
          const SizedBox(height: 12),
          _Actions(order: order),
          if (order.status == 'cancelled' || order.returnCharge > 0) ...[
            const SizedBox(height: 12),
            _ReturnedBanner(order: order),
          ],
          const SizedBox(height: 16),
          _Section(
            title: 'Order summary',
            icon: Icons.info_outline,
            child: Row(
              children: [
                Expanded(child: _stat('Status', child: OrderStatusBadge(order.status))),
                Expanded(child: _stat('Delivery', text: order.deliveryLabel)),
                Expanded(child: _stat('Delivered on', text: order.deliveredOn ?? 'Not yet')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Items (${order.itemsCount})',
            icon: Icons.inventory_2_outlined,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < order.items.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.borderHeader),
                  _ItemRow(item: order.items[i], deliveredOn: order.deliveredOn),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'What you get, and what was cut',
            icon: Icons.account_balance_wallet_outlined,
            child: _MoneyBlock(order: order),
          ),
          if (order.courier != null) ...[
            const SizedBox(height: 14),
            _Section(
              title: 'Courier and tracking',
              icon: Icons.local_shipping_outlined,
              child: Row(
                children: [
                  Expanded(child: _stat('Courier', text: order.courier ?? '')),
                  Expanded(child: _stat('Tracking ID', text: order.trackingId ?? '-')),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          _Section(
            title: 'Progress',
            icon: Icons.timeline,
            child: _Timeline(steps: order.timeline),
          ),
        ],
      ),
    );
  }

  static Widget _stat(String label, {String? text, Widget? child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(),
            style: const TextStyle(
                fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Color(0xFF94A3B8))),
        const SizedBox(height: 6),
        child ??
            Text(text ?? '',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.slate900)),
      ],
    );
  }
}

/// White card with the web panel's grey title strip.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.child, this.padding = const EdgeInsets.all(16)});
  final String title;
  final IconData icon;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: const [BoxShadow(color: Color(0x0F0F172A), blurRadius: 24, offset: Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: const BoxDecoration(
              color: Color(0xFFF8F9FA),
              border: Border(bottom: BorderSide(color: Color(0xFFE9ECEF), width: 1.5)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                ),
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Order number, status and the amount the vendor gets, at a glance.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.order});
  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(order.status);
    return AccentCard(
      accent: color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.receipt_long_outlined, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Order', style: TextStyle(fontSize: 12, color: AppColors.slate500)),
                    Text(order.number,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                  ],
                ),
              ),
              OrderStatusBadge(order.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.slate500),
              const SizedBox(width: 6),
              Text('Placed ${order.placedAt}', style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                const Expanded(
                  child: Text('You get for this order',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF166534))),
                ),
                Text(rupees(order.youGet),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _green)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(order.isQuick ? Icons.bolt : Icons.local_shipping_outlined, '${order.deliveryLabel} delivery'),
              _chip(Icons.shopping_bag_outlined, '${order.itemsCount} ${order.itemsCount == 1 ? 'item' : 'items'}'),
              _chip(Icons.sell_outlined, 'Customer pays ${rupees(order.selling + order.takshCharge)}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.slate700),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.slate700)),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.order});
  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, IconData icon, Color color, Color bg, VoidCallback onTap) {
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      );
      return Expanded(
        child: Material(
          color: bg,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: SizedBox(
              height: 46,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 8),
                  Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        btn('Get help', Icons.help_outline, const Color(0xFFB45309), const Color(0xFFFFF7EA),
            () => context.push(AppRoutes.ticketCreate)),
        if (order.hasLabel) ...[
          const SizedBox(width: 10),
          btn(
            'Print label',
            Icons.print_outlined,
            AppColors.slate700,
            Colors.white,
            () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shipping label downloaded'))),
          ),
        ],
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: Color(0xFFB91C1C), size: 22),
          const SizedBox(width: 10),
          Expanded(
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
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, this.deliveredOn});
  final OrderItem item;
  final String? deliveredOn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  item.name.isEmpty ? '?' : item.name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    if (item.options.isNotEmpty)
                      Text(item.options, style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                  ],
                ),
              ),
              Text('x${item.qty}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate700)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.slateBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderHeader),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _OrderDetailPageState._stat('SKU', text: item.sku)),
                    Expanded(
                      child: _OrderDetailPageState._stat('Cut',
                          child: Text(item.cut > 0 ? '-${rupees(item.cut)}' : '-',
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: item.cut > 0 ? AppColors.danger : AppColors.slate500))),
                    ),
                    Expanded(child: _OrderDetailPageState._stat('Return window', text: '${item.returnDays} days')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Selling ${rupees(item.selling)} + charge ${rupees(item.charge)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ),
              Text('You get ${rupees(item.youGet)}',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _green)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoneyBlock extends StatelessWidget {
  const _MoneyBlock({required this.order});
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line('Selling price of your items', rupees(order.selling), bold: true, color: AppColors.slate900),
        for (final c in cuts)
          _line(
            c[0] as String,
            (c[1] as double) > 0 ? '-${rupees(c[1] as double)}' : '-',
            color: (c[1] as double) > 0 ? AppColors.danger : const Color(0xFF94A3B8),
          ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              const Expanded(
                child: Text('You get for this order',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF166534))),
              ),
              Text(rupees(order.youGet),
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _green)),
            ],
          ),
        ),
        if (order.returnCharge > 0) ...[
          const SizedBox(height: 4),
          _line('Return charge, because the order came back', '-${rupees(order.returnCharge)}', color: AppColors.danger),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.slateBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Paid to you after the return',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                ),
                Text(rupees(order.payout),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Text(
          'These are the numbers the order was placed with. Changing the product later only affects new orders. '
          'The Taksh charge of ${rupees(order.takshCharge)} is added on top of the selling price and paid by the customer, so it never comes out of your share.',
          style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.slate500),
        ),
      ],
    );
  }

  Widget _line(String label, String value, {bool bold = false, Color color = AppColors.slate700}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEEF2F7)))),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                    color: bold ? AppColors.slate900 : AppColors.slate700)),
          ),
          Text(value, style: TextStyle(fontSize: 13.5, fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: color)),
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
