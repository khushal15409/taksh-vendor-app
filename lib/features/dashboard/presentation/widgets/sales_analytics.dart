import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/dashboard_mock.dart';
import 'format.dart';

/// Sales analytics: Today / This week / This month summary + 7-day bar chart.
class SalesAnalytics extends StatefulWidget {
  const SalesAnalytics({super.key});

  @override
  State<SalesAnalytics> createState() => _SalesAnalyticsState();
}

class _SalesAnalyticsState extends State<SalesAnalytics> {
  int _period = 0;

  @override
  Widget build(BuildContext context) {
    final p = kMockSalesPeriods[_period];
    var peak = 1.0;
    for (final v in kMockWeekSales) {
      if (v > peak) peak = v;
    }
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < kMockSalesPeriods.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _chip(
                  kMockSalesPeriods[i].label,
                  i == _period,
                  () => setState(() => _period = i),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Text(
            inr(p.amount, decimals: 0),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                '${p.orders} orders',
                style: const TextStyle(fontSize: 12, color: AppColors.slate500),
              ),
              const SizedBox(width: 10),
              Text(
                '${p.change} vs previous',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF15803D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Last 7 days',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.slate700,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < kMockWeekSales.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${(kMockWeekSales[i] / 1000).toStringAsFixed(1)}k',
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.slate500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            height: 100 * (kMockWeekSales[i] / peak),
                            decoration: BoxDecoration(
                              color: i == kMockWeekSales.length - 1
                                  ? AppColors.primary
                                  : const Color(0xFFB8DDF3),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFEDF2F7))),
            ),
            child: Row(
              children: [
                for (final d in kMockWeekDays)
                  Expanded(
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.slate500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: on ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: on ? AppColors.slate900 : AppColors.borderSoft,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: on ? Colors.white : AppColors.slate700,
          ),
        ),
      ),
    );
  }
}
