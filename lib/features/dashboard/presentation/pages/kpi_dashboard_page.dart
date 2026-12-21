import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/kpi_mock.dart';
import '../widgets/format.dart';

class KpiDashboardPage extends StatelessWidget {
  const KpiDashboardPage({super.key});

  static const TextStyle _label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
    color: Color(0xFF94A3B8),
  );

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'KPI Dashboard',
      route: AppRoutes.kpi,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How your shop is doing',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                    SizedBox(height: 4),
                    Text('Every amount here is what you earn, after our charges. It is not what the customer paid.',
                        style: TextStyle(fontSize: 13, color: AppColors.slate500, height: 1.5)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _pill('Store open', const Color(0xFFDCFCE7), const Color(0xFF15803D)),
            ],
          ),
          const SizedBox(height: 18),
          _needsYou(context),
          const SizedBox(height: 22),
          const Text('What you have earned',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          const SizedBox(height: 10),
          _earnedGrid(context),
          const SizedBox(height: 18),
          _trend(),
          const SizedBox(height: 22),
          _ordersSection(context),
          const SizedBox(height: 22),
          _serving(),
          const SizedBox(height: 16),
          _products(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _pill(String t, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
      );

  Widget _panelHead(String title, {String? sub, Widget? trailing}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDF2F7)))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                if (sub != null) Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _panel(List<Widget> children) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: const [BoxShadow(color: Color(0x0F0F172A), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _needsYou(BuildContext context) {
    const tones = <String, List<Object>>{
      'high': [Color(0xFFFEE2E2), Color(0xFFB91C1C), 'Do this first'],
      'medium': [Color(0xFFFEF3C7), Color(0xFFB45309), 'Worth doing'],
      'low': [Color(0xFFF1F5F9), Color(0xFF475569), 'When you can'],
    };
    return _panel([
      _panelHead('Needs you',
          trailing: Text('${kMockKpiTodo.length} things', style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))),
      for (final t in kMockKpiTodo)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEDF2F7)))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _pill(tones[t.urgency]![2] as String, tones[t.urgency]![0] as Color, tones[t.urgency]![1] as Color),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t.text, style: const TextStyle(fontSize: 14, color: AppColors.slate700))),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(onPressed: () => context.go(AppRoutes.orders), child: Text(t.action)),
              ),
            ],
          ),
        ),
    ]);
  }

  Widget _card(String label, String value, String sub, {Color valueColor = AppColors.slate900, Color? subColor, VoidCallback? onTap}) {
    return TkCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: _label),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: valueColor)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(fontSize: 12, fontWeight: subColor == null ? FontWeight.w400 : FontWeight.w600, color: subColor ?? const Color(0xFF94A3B8))),
        ],
      ),
    );
  }

  Widget _earnedGrid(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _card('Today', inr(4520), '6 orders')),
            const SizedBox(width: 10),
            Expanded(child: _card('This month', inr(84230), '+12% vs last month', subColor: const Color(0xFF15803D))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _card('All time', inr(412650), '${inr(398200)} on delivered orders')),
            const SizedBox(width: 10),
            Expanded(
              child: _card('Free to withdraw', inr(26400), '${inr(5200)} still to be paid in',
                  valueColor: const Color(0xFF15803D), onTap: () => context.go(AppRoutes.wallet)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _trend() {
    var peak = 1.0;
    var total = 0.0;
    for (final v in kMockKpiTrend) {
      total += v;
      if (v > peak) peak = v;
    }
    return _panel([
      _panelHead('Earnings, last 14 days', sub: '${inr(total)} in total'),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SizedBox(
              height: 176,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final v in kMockKpiTrend)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Container(
                          height: 176 * (v / peak) < 4 ? 4 : 176 * (v / peak),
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
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.only(top: 8),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFEDF2F7)))),
              child: Row(
                children: [
                  for (var i = 0; i < kMockKpiTrendDates.length; i++)
                    Expanded(
                      child: Text(
                        (i == 0 || i == 6 || i == 13) ? kMockKpiTrendDates[i] : '',
                        textAlign: TextAlign.center,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _ordersSection(BuildContext context) {
    const boxes = <List<Object>>[
      ['Received', 3, Color(0xFFFEF3C7), Color(0xFFB45309)],
      ['Accepted', 2, Color(0xFFDBEAFE), Color(0xFF1D4ED8)],
      ['Ready to ship', 2, Color(0xFFE0E7FF), Color(0xFF4338CA)],
      ['On the way', 2, Color(0xFFDBEAFE), Color(0xFF1D4ED8)],
      ['Delivered', 1204, Color(0xFFDCFCE7), Color(0xFF15803D)],
      ['Cancelled', 18, Color(0xFFFEE2E2), Color(0xFFB91C1C)],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your orders',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
        const SizedBox(height: 2),
        const Text('1,231 all time \u00B7 214 this month', style: TextStyle(fontSize: 13, color: AppColors.slate500)),
        const SizedBox(height: 10),
        for (var i = 0; i < boxes.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(child: _orderBox(context, boxes[i])),
                const SizedBox(width: 10),
                Expanded(child: _orderBox(context, boxes[i + 1])),
              ],
            ),
          ),
      ],
    );
  }

  Widget _orderBox(BuildContext context, List<Object> b) {
    return TkCard(
      onTap: () => context.go(AppRoutes.orders),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _pill(b[0] as String, b[2] as Color, b[3] as Color),
          const SizedBox(height: 12),
          Text('${b[1]}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.slate900)),
        ],
      ),
    );
  }

  Widget _serving() {
    const bars = <List<Object>>[
      ['Delivered', 94, Color(0xFF16A34A)],
      ['Cancelled', 4, Color(0xFFDC2626)],
      ['Returned', 2, Color(0xFFF59E0B)],
    ];
    return _panel([
      _panelHead('How well you are serving'),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final b in bars) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(b[0] as String, style: const TextStyle(fontSize: 14, color: Color(0xFF475569))),
                  Text('${b[1]}%',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (b[1] as int) / 100,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation<Color>(b[2] as Color),
                ),
              ),
              const SizedBox(height: 14),
            ],
            const Text('Out of 1,222 finished orders.', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
            const Divider(height: 28),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('YOU EARN PER ORDER', style: _label),
                      const SizedBox(height: 4),
                      Text(inr(337.7),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                    ],
                  ),
                ),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CUSTOMER RATING', style: _label),
                      SizedBox(height: 4),
                      Text.rich(TextSpan(
                        text: '4.6 ',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900),
                        children: [TextSpan(text: '/ 5', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF94A3B8)))],
                      )),
                      Text('328 reviews', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ]);
  }

  Widget _products(BuildContext context) {
    const stats = <List<Object>>[
      ['On sale', 192, Color(0xFF15803D)],
      ['Switched off', 41, Color(0xFF475569)],
      ['Rejected', 15, Color(0xFFB91C1C)],
    ];
    return _panel([
      _panelHead('Your products',
          trailing: GestureDetector(
            onTap: () => context.go(AppRoutes.products),
            child: const Text('See all',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
          )),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (final s in stats)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((s[0] as String).toUpperCase(), style: _label),
                        const SizedBox(height: 4),
                        Text('${s[1]}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: s[2] as Color)),
                      ],
                    ),
                  ),
              ],
            ),
            const Divider(height: 28),
            Row(
              children: [
                const Expanded(
                  child: Text('Stock',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                ),
                GestureDetector(
                  onTap: () => context.go(AppRoutes.inventory),
                  child: const Text('Manage',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _pill('2 out of stock', const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
                _pill('2 running low', const Color(0xFFFEF3C7), const Color(0xFFB45309)),
              ],
            ),
            const SizedBox(height: 10),
            for (final r in kMockKpiStock)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppColors.slateBg, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.slate900)),
                          Text(r.sku, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                        ],
                      ),
                    ),
                    _pill(r.available <= 0 ? 'Out' : '${r.available} left',
                        r.available <= 0 ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7),
                        r.available <= 0 ? const Color(0xFFB91C1C) : const Color(0xFFB45309)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}
