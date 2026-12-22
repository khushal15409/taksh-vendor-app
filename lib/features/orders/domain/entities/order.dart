/// One line of an order (web: vendor/orders/show items table).
class OrderItem {
  const OrderItem({
    required this.name,
    required this.options,
    required this.sku,
    required this.qty,
    required this.selling,
    required this.charge,
    required this.cut,
    required this.returnDays,
    this.youGetFixed,
  });

  final String name;
  final String options;
  final String sku;
  final int qty;

  /// Selling price of the line.
  final double selling;

  /// Taksh charge on the line (paid by the customer).
  final double charge;

  /// Commission + TCS + TDS + vendor GST on the line.
  final double cut;
  final int returnDays;

  /// What the server worked out for the line (live orders). Mock orders compute it.
  final double? youGetFixed;

  double get youGet => youGetFixed ?? selling - cut;
}

class TrackingStep {
  const TrackingStep(this.label, this.at, this.done);
  final String label;
  final String at;
  final bool done;
}

class OrderEntity {
  const OrderEntity({
    required this.id,
    required this.number,
    required this.placedDate,
    required this.placedAt,
    required this.deliveryLabel,
    required this.isQuick,
    required this.status,
    required this.items,
    required this.commission,
    required this.vendorGst,
    required this.tcs,
    required this.tds,
    required this.gateway,
    required this.takshCharge,
    this.deliveredOn,
    this.courier,
    this.trackingId,
    this.returnCharge = 0,
    this.timeline = const [],
    this.youGetFixed,
  });

  final String id;
  final String number;
  final String placedDate; // 12 Dec 2026
  final String placedAt; // 12 Dec 2026, 04:15 PM
  final String deliveryLabel;
  final bool isQuick;

  /// received | accepted | ready | on_the_way | delivered | cancelled
  final String status;
  final List<OrderItem> items;
  final double commission;
  final double vendorGst;
  final double tcs;
  final double tds;
  final double gateway;
  final double takshCharge;
  final String? deliveredOn;
  final String? courier;
  final String? trackingId;
  final double returnCharge;
  final List<TrackingStep> timeline;

  /// What the server worked out for the whole order (live orders). Mock orders compute it.
  final double? youGetFixed;

  int get itemsCount => items.fold<int>(0, (sum, i) => sum + i.qty);
  double get selling => items.fold<double>(0, (sum, i) => sum + i.selling);
  double get totalCuts => commission + vendorGst + tcs + tds + gateway;
  double get youGet => youGetFixed ?? selling - totalCuts;
  double get payout => youGet - returnCharge;
  bool get hasLabel => !isQuick;
}
