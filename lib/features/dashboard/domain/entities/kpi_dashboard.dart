import 'package:equatable/equatable.dart';

/// Everything on the KPI Dashboard, worked out by the server with the web panel's rules.
/// Amounts are what the vendor earns, never what the customer paid.
class KpiDashboard extends Equatable {
  const KpiDashboard({
    required this.storeStatus,
    required this.money,
    required this.orders,
    required this.quality,
    required this.trend,
    required this.catalogue,
    required this.stock,
    required this.todo,
  });

  /// 'open' or 'closed'.
  final String storeStatus;
  final KpiMoney money;
  final KpiOrders orders;
  final KpiQuality quality;
  final KpiTrend trend;
  final KpiCatalogue catalogue;
  final KpiStock stock;
  final List<KpiTodo> todo;

  bool get storeOpen => storeStatus == 'open';

  @override
  List<Object?> get props => [storeStatus, money, orders, quality, trend, catalogue, stock, todo];
}

class KpiMoney extends Equatable {
  const KpiMoney({
    required this.today,
    required this.thisMonth,
    required this.monthChange,
    required this.allTime,
    required this.delivered,
    required this.onHold,
    required this.available,
    required this.waiting,
  });
  final double today;
  final double thisMonth;

  /// Percent against last month; null when last month earned nothing.
  final double? monthChange;
  final double allTime;
  final double delivered;

  /// Already asked to withdraw.
  final double onHold;
  final double available;

  /// Earned, not paid into the wallet yet.
  final double waiting;

  @override
  List<Object?> get props => [today, thisMonth, monthChange, allTime, delivered, onHold, available, waiting];
}

class KpiOrders extends Equatable {
  const KpiOrders({required this.byTab, required this.total, required this.thisMonth, required this.today});

  /// Tab key (received, accepted, ready, on_the_way, delivered, cancelled) -> count.
  final Map<String, int> byTab;
  final int total;
  final int thisMonth;
  final int today;
  int of(String tab) => byTab[tab] ?? 0;

  @override
  List<Object?> get props => [byTab, total, thisMonth, today];
}

class KpiQuality extends Equatable {
  const KpiQuality({
    required this.finished,
    required this.deliveredRate,
    required this.cancelledRate,
    required this.returnedRate,
    required this.perOrder,
    required this.rating,
    required this.reviewCount,
  });
  final int finished;
  final double deliveredRate;
  final double cancelledRate;
  final double returnedRate;
  final double perOrder;
  final double rating;
  final int reviewCount;

  @override
  List<Object?> get props => [finished, deliveredRate, cancelledRate, returnedRate, perOrder, rating, reviewCount];
}

class KpiDay extends Equatable {
  const KpiDay({required this.date, required this.label, required this.earned});
  final String date; // "17 Dec"
  final String label; // "Thu 17 Dec"
  final double earned;

  @override
  List<Object?> get props => [date, label, earned];
}

class KpiTrend extends Equatable {
  const KpiTrend({required this.days, required this.peak, required this.total});
  final List<KpiDay> days;
  final double peak;
  final double total;

  @override
  List<Object?> get props => [days, peak, total];
}

class KpiCatalogue extends Equatable {
  const KpiCatalogue({required this.active, required this.inactive, required this.rejected});
  final int active;
  final int inactive;
  final int rejected;

  @override
  List<Object?> get props => [active, inactive, rejected];
}

class KpiStock extends Equatable {
  const KpiStock({required this.outCount, required this.lowCount, required this.items});
  final int outCount;
  final int lowCount;

  /// The most urgent rows only; the two counts cover everything.
  final List<KpiStockRow> items;

  @override
  List<Object?> get props => [outCount, lowCount, items];
}

class KpiStockRow extends Equatable {
  const KpiStockRow({required this.name, required this.sku, required this.available});
  final String name;
  final String sku;
  final int available;

  @override
  List<Object?> get props => [name, sku, available];
}

class KpiTodo extends Equatable {
  const KpiTodo({
    required this.urgency,
    required this.text,
    required this.action,
    required this.screen,
    this.status,
  });

  /// 'high' | 'medium' | 'low'
  final String urgency;
  final String text;
  final String action;

  /// 'orders' | 'inventory' | 'products' | 'wallet' | 'product_add'
  final String screen;

  /// The orders tab to open, when [screen] is 'orders'.
  final String? status;

  @override
  List<Object?> get props => [urgency, text, action, screen, status];
}
