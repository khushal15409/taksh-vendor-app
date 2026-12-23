import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/kpi_mock.dart';
import '../widgets/format.dart';

/// KPI dashboard: what needs the vendor first, then earnings, orders, trend, service quality and products.
class KpiDashboardPage extends StatelessWidget {
  const KpiDashboardPage({super.key});

  static const Color _green = Color(0xFF15803D);
  static const Color _red = Color(0xFFB91C1C);
  static const Color _amber = Color(0xFFB45309);
  static const Color _muted = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'KPI Dashboard',
      route: AppRoutes.kpi,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
        children: [
          _needsYou(context),
          const SizedBox(height: 12),
          _earned(context),
          const SizedBox(height: 12),
          _orders(context),
          const SizedBox(height: 12),
          _trend(),
          const SizedBox(height: 12),
          _serving(),
          const SizedBox(height: 12),
          _products(context),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- building blocks

  Widget _pill(String t, Color bg, Color fg, {double size = 11.5}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: fg)),
      );

  /// White panel with a coloured accent bar, an icon title and an optional trailing widget.
  Widget _panel(String title, IconData icon, Color color, List<Widget> children, {Widget? trailing}) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0A0F172A), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.07),
              border: const Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                IconTile(icon: icon, color: color, size: 26),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _link(String t, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
      );

  // ---------------------------------------------------------------- sections

  Widget _needsYou(BuildContext context) {
    const tones = <String, List<Object>>{
      'high': [Color(0xFFFEE2E2), _red, 'Do first'],
      'medium': [Color(0xFFFEF3C7), _amber, 'Worth doing'],
      'low': [Color(0xFFF1F5F9), Color(0xFF475569), 'When free'],
    };
    return _panel(
      'Needs you',
      Icons.notifications_active_outlined,
      _red,
      [
        for (var i = 0; i < kMockKpiTodo.length; i++)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
            decoration: BoxDecoration(
              border: i == kMockKpiTodo.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _pill(
                        tones[kMockKpiTodo[i].urgency]![2] as String,
                        tones[kMockKpiTodo[i].urgency]![0] as Color,
                        tones[kMockKpiTodo[i].urgency]![1] as Color,
                        size: 10.5,
                      ),
                      const SizedBox(height: 4),
                      Text(kMockKpiTodo[i].text, style: const TextStyle(fontSize: 13, color: AppColors.slate700, height: 1.3)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 34,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: Size.zero),
                    onPressed: () => context.go(AppRoutes.orders),
                    child: Text(kMockKpiTodo[i].action, style: const TextStyle(fontSize: 12.5)),
                  ),
                ),
              ],
            ),
          ),
      ],
      trailing: _pill('${kMockKpiTodo.length}', const Color(0xFFFEE2E2), _red),
    );
  }

  Widget _stat(String label, String value, String sub, {Color valueColor = AppColors.slate900, Color subColor = _muted, VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(color: AppColors.slateBg, borderRadius: BorderRadius.circular(10)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(),
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: _muted)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: valueColor)),
              ),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: subColor)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _earned(BuildContext context) {
    return _panel('Earnings', Icons.currency_rupee, _green, [
      Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              children: [
                _stat('Today', inr(4520), '6 orders'),
                const SizedBox(width: 8),
                _stat('This month', inr(84230), '+12% vs last month', subColor: _green),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _stat('All time', inr(412650), '${inr(398200)} delivered'),
                const SizedBox(width: 8),
                _stat('Free to withdraw', inr(26400), '${inr(5200)} to come',
                    valueColor: _green, onTap: () => context.go(AppRoutes.wallet)),
              ],
            ),
          ],
        ),
      ),
    ], trailing: const Text('after our charges', style: TextStyle(fontSize: 11, color: _muted)));
  }

  Widget _orders(BuildContext context) {
    const boxes = <List<Object>>[
      ['Received', 3, Color(0xFFFEF3C7), _amber],
      ['Accepted', 2, Color(0xFFDBEAFE), Color(0xFF1D4ED8)],
      ['Ready', 2, Color(0xFFE0E7FF), Color(0xFF4338CA)],
      ['On the way', 2, Color(0xFFDBEAFE), Color(0xFF1D4ED8)],
      ['Delivered', 1204, Color(0xFFDCFCE7), _green],
      ['Cancelled', 18, Color(0xFFFEE2E2), _red],
    ];
    return _panel(
      'Orders',
      Icons.assignment_outlined,
      const Color(0xFF9333EA),
      [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              for (var r = 0; r < 2; r++) ...[
                if (r > 0) const SizedBox(height: 8),
                Row(
                  children: [
                    for (var c = 0; c < 3; c++) ...[
                      if (c > 0) const SizedBox(width: 8),
                      Expanded(child: _orderBox(context, boxes[r * 3 + c])),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
      trailing: const Text('1,231 total · 214 this month', style: TextStyle(fontSize: 11, color: _muted)),
    );
  }

  Widget _orderBox(BuildContext context, List<Object> b) {
    return GestureDetector(
      onTap: () => context.go(AppRoutes.orders),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: b[2] as Color, borderRadius: BorderRadius.circular(10)),
        child: Column(
          children: [
            Text('${b[1]}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: b[3] as Color)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(b[0] as String, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: b[3] as Color)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trend() {
    var peak = 1.0;
    var total = 0.0;
    for (final v in kMockKpiTrend) {
      total += v;
      if (v > peak) peak = v;
    }
    const h = 96.0;
    return _panel(
      'Last 14 days',
      Icons.show_chart,
      AppColors.primary,
      [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            children: [
              SizedBox(
                height: h,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final v in kMockKpiTrend)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Container(
                            height: h * (v / peak) < 4 ? 4 : h * (v / peak),
                            decoration: BoxDecoration(
                              color: v > 0 ? AppColors.primary : const Color(0xFFE2E8F0),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (var i = 0; i < kMockKpiTrendDates.length; i++)
                    Expanded(
                      child: Text(
                        (i == 0 || i == 6 || i == 13) ? kMockKpiTrendDates[i] : '',
                        textAlign: TextAlign.center,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: const TextStyle(fontSize: 10, color: _muted),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
      trailing: Text(inr(total), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _green)),
    );
  }

  Widget _serving() {
    const bars = <List<Object>>[
      ['Delivered', 94, Color(0xFF16A34A)],
      ['Cancelled', 4, Color(0xFFDC2626)],
      ['Returned', 2, Color(0xFFF59E0B)],
    ];
    return _panel('Service quality', Icons.verified_outlined, const Color(0xFF0EA5E9), [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          children: [
            for (final b in bars)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  children: [
                    SizedBox(width: 70, child: Text(b[0] as String, style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (b[1] as int) / 100,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFF1F5F9),
                          valueColor: AlwaysStoppedAnimation<Color>(b[2] as Color),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: Text('${b[1]}%',
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 3),
            Row(
              children: [
                _stat('You earn / order', inr(337.7), ''),
                const SizedBox(width: 8),
                _stat('Rating', '4.6 / 5', '328 reviews', valueColor: AppColors.slate900),
              ],
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _products(BuildContext context) {
    const stats = <List<Object>>[
      ['On sale', 192, _green],
      ['Switched off', 41, Color(0xFF475569)],
      ['Rejected', 15, _red],
    ];
    return _panel(
      'Products',
      Icons.view_in_ar_outlined,
      const Color(0xFF7C3AED),
      [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var i = 0; i < stats.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    _stat(stats[i][0] as String, '${stats[i][1]}', '', valueColor: stats[i][2] as Color),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _pill('2 out of stock', const Color(0xFFFEE2E2), _red),
                  const SizedBox(width: 6),
                  _pill('2 running low', const Color(0xFFFEF3C7), _amber),
                  const Spacer(),
                  _link('Stock', () => context.go(AppRoutes.inventory)),
                ],
              ),
              const SizedBox(height: 8),
              for (final r in kMockKpiStock)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.slateBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: r.name,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900),
                            children: [TextSpan(text: '  ${r.sku}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400, color: _muted))],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _pill(r.available <= 0 ? 'Out' : '${r.available} left',
                          r.available <= 0 ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7), r.available <= 0 ? _red : _amber,
                          size: 10.5),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      trailing: _link('See all', () => context.go(AppRoutes.products)),
    );
  }
}
