/// Order buckets used on the vendor dashboard tabs.
enum OrderStatus { received, accepted, ready, onTheWay, delivered, cancelled }

extension OrderStatusX on OrderStatus {
  /// Tab label from the web dashboard.
  String get tabLabel {
    switch (this) {
      case OrderStatus.received:
        return 'New Orders';
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.ready:
        return 'Ready to Ship';
      case OrderStatus.onTheWay:
        return 'On the Way';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Badge label on the order card ('Pending' is what the web shows for received).
  String get badgeLabel => this == OrderStatus.received ? 'Pending' : tabLabel;
}

class VendorOrder {
  const VendorOrder({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.status,
    required this.isQuick,
    required this.amount,
    required this.items,
    required this.customer,
    this.selling = 0,
    this.charge = 0,
    this.thumb,
  });

  final int id;
  final String number;
  final String createdAt;
  final OrderStatus status;

  /// 30 min (quick) delivery vs Standard delivery.
  final bool isQuick;
  final double amount;
  final int items;
  final String customer;

  /// Selling price and Taksh charge of the order (amount is what the shop gets).
  final double selling;
  final double charge;

  /// First product photo of the order (null when it has none).
  final String? thumb;

  String get deliveryLabel => isQuick ? '30 min' : 'Standard';

  VendorOrder copyWith({OrderStatus? status}) => VendorOrder(
        id: id,
        number: number,
        createdAt: createdAt,
        status: status ?? this.status,
        isQuick: isQuick,
        amount: amount,
        items: items,
        customer: customer,
        selling: selling,
        charge: charge,
        thumb: thumb,
      );
}
