import '../domain/entities/kpi_dashboard.dart';

double _d(Object? v) => v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? 0);
int _i(Object? v) => _d(v).toInt();
Map<dynamic, dynamic> _m(Object? v) => v is Map ? v : const {};
Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];

/// GET /vendor/kpi-dashboard -> [KpiDashboard].
KpiDashboard kpiDashboardFromApi(Map<String, dynamic> j) {
  final money = _m(j['money']);
  final orders = _m(j['orders']);
  final quality = _m(j['quality']);
  final trend = _m(j['trend']);
  final catalogue = _m(j['catalogue']);
  final stock = _m(j['stock']);
  return KpiDashboard(
    storeStatus: '${j['store_status'] ?? 'open'}',
    money: KpiMoney(
      today: _d(money['today']),
      thisMonth: _d(money['this_month']),
      monthChange: money['month_change'] == null ? null : _d(money['month_change']),
      allTime: _d(money['all_time']),
      delivered: _d(money['delivered']),
      onHold: _d(money['on_hold']),
      available: _d(money['available']),
      waiting: _d(money['waiting']),
    ),
    orders: KpiOrders(
      byTab: {
        for (final tab in const ['received', 'accepted', 'ready', 'on_the_way', 'delivered', 'cancelled'])
          tab: _i(orders[tab]),
      },
      total: _i(orders['total']),
      thisMonth: _i(orders['this_month']),
      today: _i(orders['today']),
    ),
    quality: KpiQuality(
      finished: _i(quality['finished']),
      deliveredRate: _d(quality['delivered_rate']),
      cancelledRate: _d(quality['cancelled_rate']),
      returnedRate: _d(quality['returned_rate']),
      perOrder: _d(quality['per_order']),
      rating: _d(quality['rating']),
      reviewCount: _i(quality['review_count']),
    ),
    trend: KpiTrend(
      days: [
        for (final r in _rows(trend['days']))
          KpiDay(date: '${r['date'] ?? ''}', label: '${r['label'] ?? ''}', earned: _d(r['earned'])),
      ],
      peak: _d(trend['peak']),
      total: _d(trend['total']),
    ),
    catalogue: KpiCatalogue(
      active: _i(catalogue['active']),
      inactive: _i(catalogue['inactive']),
      rejected: _i(catalogue['rejected']),
    ),
    stock: KpiStock(
      outCount: _i(stock['out_count']),
      lowCount: _i(stock['low_count']),
      items: [
        for (final r in _rows(stock['items']))
          KpiStockRow(name: '${r['product_name'] ?? ''}', sku: '${r['sku'] ?? ''}', available: _i(r['available'])),
      ],
    ),
    todo: [
      for (final r in _rows(j['todo']))
        KpiTodo(
          urgency: '${r['urgency'] ?? 'low'}',
          text: '${r['text'] ?? ''}',
          action: '${r['action'] ?? ''}',
          screen: '${r['screen'] ?? ''}',
          status: r['status'] as String?,
        ),
    ],
  );
}
