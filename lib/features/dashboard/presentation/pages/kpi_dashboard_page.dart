import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/kpi_dashboard.dart';
import '../bloc/kpi_cubit.dart';
import '../widgets/format.dart';

/// How the shop is doing: the same figures as the vendor web panel's KPI Dashboard, live from the API.
class KpiDashboardPage extends StatelessWidget {
  const KpiDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<KpiCubit>()..load(),
      child: const _KpiView(),
    );
  }
}

class _KpiView extends StatelessWidget {
  const _KpiView();

  static const EdgeInsets _side = EdgeInsets.symmetric(horizontal: 16);

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'KPI Dashboard',
      route: AppRoutes.kpi,
      isRoot: true,
      body: BlocConsumer<KpiCubit, KpiState>(
        // A failed refresh keeps the last figures on screen and only says so.
        listenWhen: (_, s) => s.error != null && s.data != null,
        listener: (context, s) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.error!))),
        builder: (context, s) {
          final data = s.data;
          if (data != null) {
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: context.read<KpiCubit>().load,
              child: _content(context, data),
            );
          }
          if (s.loading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.error ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.slate500),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: context.read<KpiCubit>().load,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, KpiDashboard d) {
    // Each group of counts stays at the top until the next group reaches it.
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _intro(d)),
        // Numbers and charts first ...
        SliverMainAxisGroup(
          slivers: tkStickySection(
            name: 'kpi-earned',
            counts: Padding(
              padding: _side,
              child: _earnedGrid(context, d.money),
            ),
            padding: _side,
            children: [
              _earnedNotes(d),
              const SizedBox(height: 10),
              _trend(d.trend),
              const SizedBox(height: 10),
            ],
          ),
        ),
        SliverMainAxisGroup(
          slivers: tkStickySection(
            name: 'kpi-orders',
            counts: Padding(
              padding: _side,
              child: Column(
                children: [
                  _head(
                    'Orders',
                    note:
                        '${grouped(d.orders.thisMonth)} this month \u00B7 ${grouped(d.orders.total)} all time',
                  ),
                  _ordersGrid(context, d.orders),
                ],
              ),
            ),
            padding: _side,
            children: [_serving(d.quality), const SizedBox(height: 10)],
          ),
        ),
        ...tkStickySection(
          name: 'kpi-products',
          counts: Padding(
            padding: _side,
            child: Column(
              children: [
                _head(
                  'Products',
                  link: 'See all',
                  onLink: () => context.go(AppRoutes.products),
                ),
                _productsGrid(d.catalogue),
              ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          // ... then the things to act on.
          children: [
            _head(
              'Needs you',
              note: d.todo.isEmpty ? null : _plural(d.todo.length, 'thing'),
            ),
            _needsYou(context, d.todo),
            const SizedBox(height: 14),
            _head(
              'Stock',
              link: 'Manage',
              onLink: () => context.go(AppRoutes.inventory),
            ),
            _stock(d.stock),
          ],
        ),
      ],
    );
  }

  static String _plural(int n, String word) =>
      '${grouped(n)} $word${n == 1 ? '' : 's'}';

  /// What the amounts mean, and whether the shop is open.
  Widget _intro(KpiDashboard d) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Every amount here is what you earn, after our charges. It is not what the customer paid.',
              style: TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ),
          const SizedBox(width: 10),
          TkBadge(
            'Store ${d.storeStatus}',
            color: d.storeOpen
                ? const Color(0xFF15803D)
                : const Color(0xFFB91C1C),
          ),
        ],
      ),
    );
  }

  /// The small line the web panel prints under each of the four amounts.
  Widget _earnedNotes(KpiDashboard d) {
    final m = d.money;
    final change = m.monthChange;
    return _panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      Column(
        children: [
          _note('Today', _plural(d.orders.today, 'order')),
          _note(
            'This month',
            change == null
                ? 'Nothing last month to compare'
                : '${change >= 0 ? '+' : ''}${trimmed(change)}% vs last month',
            color: change == null
                ? null
                : (change >= 0
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB91C1C)),
          ),
          _note('All time', '${inr(m.delivered)} on delivered orders'),
          _note(
            'Wallet',
            m.onHold > 0
                ? '${inr(m.onHold)} already requested'
                : '${inr(m.waiting)} still to be paid in',
          ),
        ],
      ),
    );
  }

  Widget _note(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color ?? AppColors.slate700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// One centred line, for a panel with nothing to show.
  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Center(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: AppColors.slate500),
      ),
    ),
  );

  Widget _head(
    String title, {
    String? note,
    String? link,
    VoidCallback? onLink,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: note == null
                ? const SizedBox.shrink()
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      note,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate500,
                      ),
                    ),
                  ),
          ),
          if (link != null)
            InkWell(
              onTap: onLink,
              child: Text(
                link,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(14)}) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }

  Widget _earnedGrid(BuildContext context, KpiMoney m) {
    return StatusPillGrid(
      columns: 2,
      labels: const ['Today', 'This month', 'All time', 'Free to withdraw'],
      icons: const [
        Icons.today_outlined,
        Icons.calendar_month_outlined,
        Icons.savings_outlined,
        Icons.account_balance_wallet_outlined,
      ],
      colors: const [
        Color(0xFF2563EB),
        Color(0xFF9333EA),
        Color(0xFFF97316),
        Color(0xFF16A34A),
      ],
      counts: [
        inr(m.today),
        inr(m.thisMonth),
        inr(m.allTime),
        inr(m.available),
      ],
      onChanged: (i) {
        if (i == 3) context.go(AppRoutes.wallet);
      },
    );
  }

  /// 14 day bar chart; tap a bar to see that day's amount. The last day is the darkest.
  Widget _trend(KpiTrend t) {
    final days = t.days;
    const height = 120.0;
    const axis = TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8));
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Earnings, last 14 days',
            style: TextStyle(fontSize: 12.5, color: AppColors.slate500),
          ),
          Text(
            inr(t.total),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 10),
          if (t.peak <= 0)
            _empty('No orders in the last 14 days.')
          else ...[
            SizedBox(
              height: height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(
                      child: Tooltip(
                        triggerMode: TooltipTriggerMode.tap,
                        message: '${days[i].label}: ${inr(days[i].earned)}',
                        child: Container(
                          // Transparent fill so the whole column, not just the bar, can be tapped.
                          color: Colors.transparent,
                          alignment: Alignment.bottomCenter,
                          padding: const EdgeInsets.symmetric(horizontal: 2.5),
                          child: Container(
                            height: (height * days[i].earned / t.peak).clamp(
                              4.0,
                              height,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              color: days[i].earned <= 0
                                  ? const Color(0xFFE2E8F0)
                                  : null,
                              gradient: days[i].earned <= 0
                                  ? null
                                  : LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: i == days.length - 1
                                          ? const [
                                              AppColors.primary,
                                              AppColors.primaryDark,
                                            ]
                                          : const [
                                              Color(0xFFB8DDF3),
                                              AppColors.primary,
                                            ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(days.first.date, style: axis),
                Text(days[(days.length - 1) ~/ 2].date, style: axis),
                Text(days.last.date, style: axis),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _ordersGrid(BuildContext context, KpiOrders o) {
    const tabs = [
      'received',
      'accepted',
      'ready',
      'on_the_way',
      'delivered',
      'cancelled',
    ];
    return StatusPillGrid(
      columns: 3,
      labels: const [
        'Received',
        'Accepted',
        'Ready to ship',
        'On the way',
        'Delivered',
        'Cancelled',
      ],
      icons: const [
        Icons.access_time,
        Icons.check_circle_outline,
        Icons.inventory_2_outlined,
        Icons.send_outlined,
        Icons.task_alt,
        Icons.cancel_outlined,
      ],
      colors: const [
        Color(0xFFD97706),
        Color(0xFF16A34A),
        Color(0xFF9333EA),
        Color(0xFF2563EB),
        Color(0xFF0D9488),
        Color(0xFFDC2626),
      ],
      counts: [for (final t in tabs) grouped(o.of(t))],
      onChanged: (i) => context.go(AppRoutes.ordersOf(tabs[i])),
    );
  }

  /// Donut of finished orders, with what each order earns and the customer rating under it.
  Widget _serving(KpiQuality q) {
    final parts = <(String, double, Color)>[
      ('Delivered', q.deliveredRate, const Color(0xFF16A34A)),
      ('Cancelled', q.cancelledRate, const Color(0xFFDC2626)),
      ('Returned', q.returnedRate, const Color(0xFFF59E0B)),
    ];
    return _panel(
      Column(
        children: [
          if (q.finished == 0)
            _empty(
              'No orders have finished yet, so there is nothing to measure.',
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 108,
                  height: 108,
                  child: CustomPaint(
                    painter: _DonutPainter([
                      for (final p in parts) (p.$2, p.$3),
                    ]),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${trimmed(q.deliveredRate)}%',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: AppColors.slate900,
                            ),
                          ),
                          const Text(
                            'delivered',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.slate500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    children: [
                      for (final p in parts)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              CircleAvatar(radius: 5, backgroundColor: p.$3),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  p.$1,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.slate700,
                                  ),
                                ),
                              ),
                              Text(
                                '${trimmed(p.$2)}%',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.slate900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'of ${_plural(q.finished, 'finished order')}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: _fact(
                  Icons.currency_rupee,
                  const Color(0xFF16A34A),
                  inr(q.perOrder),
                  'per order',
                ),
              ),
              Expanded(
                child: _fact(
                  Icons.star_rounded,
                  const Color(0xFFF59E0B),
                  q.reviewCount > 0 ? '${trimmed(q.rating)} / 5' : '-',
                  q.reviewCount > 0
                      ? _plural(q.reviewCount, 'review')
                      : 'No reviews yet',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fact(IconData icon, Color color, String value, String label) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.slate900,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: AppColors.slate500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _productsGrid(KpiCatalogue c) {
    return StatusPillGrid(
      columns: 3,
      labels: const ['On sale', 'Switched off', 'Rejected'],
      icons: const [
        Icons.storefront_outlined,
        Icons.visibility_off_outlined,
        Icons.cancel_outlined,
      ],
      colors: const [Color(0xFF16A34A), Color(0xFF64748B), Color(0xFFDC2626)],
      counts: [grouped(c.active), grouped(c.inactive), grouped(c.rejected)],
    );
  }

  /// One compact row per task, most urgent first; the whole row opens the screen it is about.
  Widget _needsYou(BuildContext context, List<KpiTodo> todo) {
    if (todo.isEmpty) {
      return _panel(
        const Column(
          children: [
            Text(
              'Nothing needs you right now.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF15803D),
              ),
            ),
            SizedBox(height: 2),
            Text(
              'No orders waiting, nothing out of stock.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF166534)),
            ),
          ],
        ),
      );
    }
    const tones = <String, Color>{
      'high': Color(0xFFDC2626),
      'medium': Color(0xFFD97706),
      'low': Color(0xFF64748B),
    };
    void open(KpiTodo t) => context.go(switch (t.screen) {
      'inventory' => AppRoutes.inventory,
      'products' => AppRoutes.products,
      'product_add' => AppRoutes.productAdd,
      'wallet' => AppRoutes.wallet,
      _ => t.status == null ? AppRoutes.orders : AppRoutes.ordersOf(t.status!),
    });
    return _panel(
      padding: EdgeInsets.zero,
      Material(
        color: Colors.transparent,
        child: Column(
          children: [
            for (var i = 0; i < todo.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFEDF2F7)),
              InkWell(
                onTap: () => open(todo[i]),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 5,
                        backgroundColor: tones[todo[i].urgency],
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              todo[i].text,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.slate900,
                              ),
                            ),
                            Text(
                              todo[i].action,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stock(KpiStock s) {
    if (s.outCount == 0 && s.lowCount == 0) {
      return _panel(
        padding: EdgeInsets.zero,
        _empty('Everything is in stock.'),
      );
    }
    return _panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (s.outCount > 0)
                    TkBadge(
                      '${grouped(s.outCount)} out of stock',
                      color: const Color(0xFFB91C1C),
                    ),
                  if (s.lowCount > 0)
                    TkBadge(
                      '${grouped(s.lowCount)} running low',
                      color: const Color(0xFFB45309),
                    ),
                ],
              ),
            ),
          ),
          for (final r in s.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate900,
                          ),
                        ),
                        Text(
                          r.sku,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TkBadge(
                    r.available <= 0 ? 'Out' : '${r.available} left',
                    color: r.available <= 0
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFFB45309),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.parts);
  final List<(double, Color)> parts;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 13.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final total = parts.fold<double>(0, (s, p) => s + p.$1);
    if (total <= 0) return;
    var start = -1.5708;
    for (final p in parts) {
      final sweep = 6.2832 * p.$1 / total;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = p.$2
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.parts != parts;
}
