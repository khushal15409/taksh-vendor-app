import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/kpi_mock.dart';
import '../widgets/format.dart';

class KpiDashboardPage extends StatelessWidget {
  const KpiDashboardPage({super.key});

  static const EdgeInsets _side = EdgeInsets.symmetric(horizontal: 16);

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'KPI Dashboard',
      route: AppRoutes.kpi,
      isRoot: true,
      // Each group of counts stays at the top until the next group reaches it.
      body: CustomScrollView(
        slivers: [
          // Numbers and charts first ...
          SliverMainAxisGroup(
            slivers: tkStickySection(
              name: 'kpi-earned',
              counts: Padding(padding: _side, child: _earnedGrid(context)),
              padding: _side,
              children: [_trend(), const SizedBox(height: 10)],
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
                      note: '214 this month \u00B7 1,231 all time',
                    ),
                    _ordersGrid(context),
                  ],
                ),
              ),
              padding: _side,
              children: [_serving(), const SizedBox(height: 10)],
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
                  _productsGrid(),
                ],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            // ... then the things to act on.
            children: [
              _head('Needs you', note: '${kMockKpiTodo.length} things'),
              _needsYou(context),
              const SizedBox(height: 14),
              _head(
                'Low stock',
                link: 'Manage',
                onLink: () => context.go(AppRoutes.inventory),
              ),
              _stock(),
            ],
          ),
        ],
      ),
    );
  }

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

  Widget _earnedGrid(BuildContext context) {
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
      counts: [inr(4520), inr(84230), inr(412650), inr(26400)],
      onChanged: (i) {
        if (i == 3) context.go(AppRoutes.wallet);
      },
    );
  }

  /// 14 day bar chart; tap a bar to see that day's amount. The last day is the darkest.
  Widget _trend() {
    var peak = 1.0;
    var total = 0.0;
    for (final v in kMockKpiTrend) {
      total += v;
      if (v > peak) peak = v;
    }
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
            inr(total),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < kMockKpiTrend.length; i++)
                  Expanded(
                    child: Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      message:
                          '${kMockKpiTrendDates[i]}: ${inr(kMockKpiTrend[i])}',
                      child: Container(
                        // Transparent fill so the whole column, not just the bar, can be tapped.
                        color: Colors.transparent,
                        alignment: Alignment.bottomCenter,
                        padding: const EdgeInsets.symmetric(horizontal: 2.5),
                        child: Container(
                          height: (height * kMockKpiTrend[i] / peak).clamp(
                            4.0,
                            height,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(5),
                            color: kMockKpiTrend[i] <= 0
                                ? const Color(0xFFE2E8F0)
                                : null,
                            gradient: kMockKpiTrend[i] <= 0
                                ? null
                                : LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: i == kMockKpiTrend.length - 1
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
              Text(kMockKpiTrendDates.first, style: axis),
              Text(
                kMockKpiTrendDates[kMockKpiTrendDates.length ~/ 2],
                style: axis,
              ),
              Text(kMockKpiTrendDates.last, style: axis),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ordersGrid(BuildContext context) {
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
      counts: const [3, 2, 2, 2, 1204, 18],
      onChanged: (_) => context.go(AppRoutes.orders),
    );
  }

  /// Donut of finished orders, with what each order earns and the customer rating under it.
  Widget _serving() {
    const parts = <(String, int, Color)>[
      ('Delivered', 94, Color(0xFF16A34A)),
      ('Cancelled', 4, Color(0xFFDC2626)),
      ('Returned', 2, Color(0xFFF59E0B)),
    ];
    return _panel(
      Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 108,
                height: 108,
                child: CustomPaint(
                  painter: _DonutPainter([for (final p in parts) (p.$2, p.$3)]),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '94%',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppColors.slate900,
                          ),
                        ),
                        Text(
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
                              '${p.$2}%',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.slate900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'of 1,222 finished orders',
                        style: TextStyle(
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
                  inr(337.7),
                  'per order',
                ),
              ),
              Expanded(
                child: _fact(
                  Icons.star_rounded,
                  const Color(0xFFF59E0B),
                  '4.6 / 5',
                  '328 reviews',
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

  Widget _productsGrid() {
    return const StatusPillGrid(
      columns: 3,
      labels: ['On sale', 'Switched off', 'Rejected'],
      icons: [
        Icons.storefront_outlined,
        Icons.visibility_off_outlined,
        Icons.cancel_outlined,
      ],
      colors: [Color(0xFF16A34A), Color(0xFF64748B), Color(0xFFDC2626)],
      counts: [192, 41, 15],
    );
  }

  /// One compact row per task, most urgent first; the whole row opens the screen it is about.
  Widget _needsYou(BuildContext context) {
    const tones = <String, Color>{
      'high': Color(0xFFDC2626),
      'medium': Color(0xFFD97706),
      'low': Color(0xFF64748B),
    };
    const routes = <String, String>{
      'Review orders': AppRoutes.orders,
      'Update stock': AppRoutes.inventory,
      'View returns': AppRoutes.returns,
      'Open settings': AppRoutes.settings,
    };
    return _panel(
      padding: EdgeInsets.zero,
      Material(
        color: Colors.transparent,
        child: Column(
          children: [
            for (var i = 0; i < kMockKpiTodo.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFEDF2F7)),
              InkWell(
                onTap: () => context.go(
                  routes[kMockKpiTodo[i].action] ?? AppRoutes.orders,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 5,
                        backgroundColor: tones[kMockKpiTodo[i].urgency],
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kMockKpiTodo[i].text,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.slate900,
                              ),
                            ),
                            Text(
                              kMockKpiTodo[i].action,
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

  Widget _stock() {
    return _panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      Column(
        children: [
          for (final r in kMockKpiStock)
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
  final List<(int, Color)> parts;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 13.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final total = parts.fold<int>(0, (s, p) => s + p.$1);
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
