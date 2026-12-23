import '../../orders/domain/entities/order.dart';
import '../domain/entities/vendor_order.dart';

const List<String> _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "21 Dec 2026, 10:42 AM" from the server's ISO time (shown in the phone's time zone).
String formatWhen(Object? iso) {
  if (iso == null) return '';
  final d = DateTime.tryParse('$iso')?.toLocal();
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}, ${h.toString().padLeft(2, '0')}:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

String formatDay(Object? iso) => formatWhen(iso).split(',').first;

double _d(Object? v) => v is num ? v.toDouble() : (double.tryParse('${v ?? ''}') ?? 0);
int _i(Object? v) => v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? 0);

/// The API's tab key ("received", "on_the_way"...) for a dashboard tab, and back.
String tabKey(OrderStatus s) {
  switch (s) {
    case OrderStatus.received:
      return 'received';
    case OrderStatus.accepted:
      return 'accepted';
    case OrderStatus.ready:
      return 'ready';
    case OrderStatus.onTheWay:
      return 'on_the_way';
    case OrderStatus.delivered:
      return 'delivered';
    case OrderStatus.cancelled:
      return 'cancelled';
  }
}

OrderStatus statusOfTab(String? tab) {
  switch (tab) {
    case 'accepted':
      return OrderStatus.accepted;
    case 'ready':
      return OrderStatus.ready;
    case 'on_the_way':
      return OrderStatus.onTheWay;
    case 'delivered':
      return OrderStatus.delivered;
    case 'cancelled':
      return OrderStatus.cancelled;
    default:
      return OrderStatus.received;
  }
}

/// One row of GET /vendor/orders. The web panel (and so the API) never shows the customer, so
/// [VendorOrder.customer] stays empty; the amount shown is what the shop gets.
VendorOrder vendorOrderFromApi(Map<String, dynamic> j) => VendorOrder(
      id: _i(j['id']),
      number: '${j['order_number'] ?? ''}',
      createdAt: formatWhen(j['created_at']),
      status: statusOfTab('${j['tab']}'),
      isQuick: j['is_quick'] == true,
      amount: _d(j['you_get']),
      items: _i(j['items_count']),
      customer: '',
      selling: _d(j['selling']),
      charge: _d(j['taksh_charge']),
      thumb: (j['thumb'] is String && (j['thumb'] as String).isNotEmpty) ? j['thumb'] as String : null,
    );

/// GET /vendor/orders/{id} as the detail screen's entity.
OrderEntity orderEntityFromApi(Map<String, dynamic> j) {
  final money = (j['money'] is Map) ? Map<String, dynamic>.from(j['money'] as Map) : <String, dynamic>{};
  final tab = '${j['tab']}';
  final items = <OrderItem>[
    for (final raw in (j['items'] is List ? j['items'] as List : const []))
      if (raw is Map)
        OrderItem(
          name: '${raw['product_name'] ?? 'Product'}',
          options: [
            for (final a in (raw['variant_attributes'] is List ? raw['variant_attributes'] as List : const []))
              if (a is Map) '${a['value']}',
          ].join(' / '),
          sku: '${raw['sku'] ?? '-'}',
          qty: _i(raw['qty']),
          selling: _d(raw['selling']),
          charge: _d(raw['taksh_charge']),
          cut: _d(raw['cut']),
          returnDays: _i(raw['return_days']),
          youGetFixed: _d(raw['you_get']),
        ),
  ];

  // Progress: the same five steps the screen always showed; times come from the order's status log.
  final rank = const ['received', 'accepted', 'ready', 'on_the_way', 'delivered'].indexOf(tab == 'cancelled' ? 'received' : tab);
  final logs = <String, String>{};
  for (final l in (j['timeline'] is List ? j['timeline'] as List : const [])) {
    if (l is Map) logs.putIfAbsent('${l['status']}', () => formatWhen(l['at']));
  }
  String at(int step, String? logKey) {
    if (step == 0) return formatWhen(j['created_at']);
    if (step == 4 && j['delivered_at'] != null) return formatWhen(j['delivered_at']);
    return logKey != null && logs[logKey] != null ? logs[logKey]! : (step <= rank ? 'Done' : 'Not yet');
  }

  const labels = ['Order placed', 'Accepted by you', 'Ready to ship', 'Picked up by courier', 'Delivered'];
  const keys = [null, 'accepted', 'ready_to_ship', null, 'delivered'];
  final courier = j['courier'] is Map ? Map<String, dynamic>.from(j['courier'] as Map) : null;

  return OrderEntity(
    id: '${j['id']}',
    number: '${j['order_number'] ?? ''}',
    placedDate: formatDay(j['created_at']),
    placedAt: formatWhen(j['created_at']),
    deliveryLabel: '${j['delivery_label'] ?? ''}',
    isQuick: j['is_quick'] == true,
    status: tab,
    items: items,
    commission: _d(money['commission']),
    vendorGst: _d(money['vendor_gst']),
    tcs: _d(money['tcs']),
    tds: _d(money['tds']),
    gateway: _d(money['gateway']),
    takshCharge: _d(money['taksh_charge']),
    deliveredOn: j['delivered_at'] == null ? null : formatDay(j['delivered_at']),
    courier: courier == null ? null : '${courier['name'] ?? ''}',
    trackingId: courier == null ? null : '${courier['tracking_id'] ?? ''}',
    returnCharge: _d(money['return_charge']),
    youGetFixed: money['you_get'] == null ? null : _d(money['you_get']),
    timeline: tab == 'cancelled'
        ? [TrackingStep('Order placed', formatWhen(j['created_at']), true), const TrackingStep('Cancelled', 'Done', true)]
        : [for (var i = 0; i < labels.length; i++) TrackingStep(labels[i], at(i, keys[i]), i <= rank)],
  );
}
