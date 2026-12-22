import '../../../dashboard/data/mock/dashboard_mock.dart';
import '../../../dashboard/domain/entities/vendor_order.dart';
import '../../domain/entities/order.dart';

/// Turns a dashboard order (the card the vendor tapped) into the full detail view.
/// Mock only: the detail API replaces this when orders go live.
OrderEntity? detailForDashboardOrder(String id) {
  for (final o in kMockOrders) {
    if ('${o.id}' == id) return _build(o);
  }
  return null;
}

String _statusKey(OrderStatus s) {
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

const List<String> _names = [
  'Cotton Kurta Set',
  'Running Shoes',
  'Steel Water Bottle',
  'Wireless Earbuds',
  'Denim Jacket',
];

OrderEntity _build(VendorOrder o) {
  final charge = (o.amount * 0.04).roundToDouble();
  final selling = o.amount - charge;
  final n = o.items < 1 ? 1 : o.items;
  final each = double.parse((selling / n).toStringAsFixed(2));
  final items = <OrderItem>[
    for (var i = 0; i < n; i++)
      OrderItem(
        name: _names[(o.id + i) % _names.length],
        options: i.isEven ? 'Blue / M' : 'Black / L',
        sku: 'SKU-${o.id}-${i + 1}',
        qty: 1,
        selling: each,
        charge: double.parse((charge / n).toStringAsFixed(2)),
        cut: double.parse((each * 0.146).toStringAsFixed(2)),
        returnDays: 7,
      ),
  ];
  final total = each * n;
  final key = _statusKey(o.status);
  final rank = const ['received', 'accepted', 'ready', 'on_the_way', 'delivered'].indexOf(key);
  const labels = ['Order placed', 'Accepted by you', 'Ready to ship', 'Picked up by courier', 'Delivered'];
  final timeline = <TrackingStep>[
    for (var i = 0; i < labels.length; i++)
      TrackingStep(labels[i], i <= rank ? (i == 0 ? o.createdAt : 'Done') : 'Not yet', i <= rank),
  ];
  return OrderEntity(
    id: '${o.id}',
    number: o.number,
    placedDate: o.createdAt.split(',').first,
    placedAt: o.createdAt,
    deliveryLabel: o.isQuick ? 'Quick' : 'Standard',
    isQuick: o.isQuick,
    status: key,
    items: items,
    commission: double.parse((total * 0.10).toStringAsFixed(2)),
    vendorGst: double.parse((total * 0.018).toStringAsFixed(2)),
    tcs: double.parse((total * 0.01).toStringAsFixed(2)),
    tds: double.parse((total * 0.01).toStringAsFixed(2)),
    gateway: double.parse((total * 0.02).toStringAsFixed(2)),
    takshCharge: charge,
    deliveredOn: key == 'delivered' ? o.createdAt.split(',').first : null,
    courier: rank >= 3 ? 'Delhivery' : null,
    trackingId: rank >= 3 ? 'DLV${o.id}00431' : null,
    timeline: timeline,
  );
}
