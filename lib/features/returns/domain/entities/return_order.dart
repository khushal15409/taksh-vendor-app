class ReturnStep {
  const ReturnStep(this.label, this.at);
  final String label;

  /// Null when the step has not happened yet.
  final String? at;
}

/// The page's two tabs. [key] is what the API calls them.
enum ReturnTab {
  onTheWay('on_the_way', 'No return is on its way to you.'),
  returned('returned', 'No return has reached you yet.');

  const ReturnTab(this.key, this.emptyText);
  final String key;
  final String emptyText;
}

/// One item a customer sent back, as the list shows it.
class ReturnOrder {
  const ReturnOrder({
    required this.id,
    required this.orderNumber,
    required this.product,
    required this.qty,
    required this.returnedQty,
    required this.reason,
    required this.approvedOn,
    required this.charge,
    this.image,
  });

  final int id;
  final String orderNumber;
  final String product;
  final String? image;

  /// Pieces on the order line, and how many of them are coming back.
  final int qty;
  final int returnedQty;
  final String reason;
  final String approvedOn;

  /// What this return costs the vendor, for the pieces coming back.
  final double charge;

  String get qtyText => returnedQty < qty ? '$returnedQty of $qty' : '$qty';
}

/// The amounts of the order line, frozen when the order was placed.
class ReturnPrice {
  const ReturnPrice({required this.youGet, required this.selling, required this.charge, required this.customer});
  final double youGet;
  final double selling;
  final double charge;
  final double customer;
}

class ReturnDetail {
  const ReturnDetail({
    required this.summary,
    required this.approvedAt,
    required this.arrived,
    required this.options,
    required this.sku,
    required this.steps,
    this.price,
    this.qcStatus,
    this.qcNotes,
  });

  final ReturnOrder summary;
  final String approvedAt;

  /// The goods are back with the vendor.
  final bool arrived;
  final String options;
  final String sku;
  final List<ReturnStep> steps;

  /// Null when the order line is no longer there.
  final ReturnPrice? price;
  final String? qcStatus;
  final String? qcNotes;
}

class ReturnsPageData {
  const ReturnsPageData({
    required this.items,
    required this.counts,
    required this.charge,
    required this.page,
    required this.lastPage,
  });
  final List<ReturnOrder> items;
  final Map<ReturnTab, int> counts;

  /// Return charge on the whole tab.
  final double charge;
  final int page;
  final int lastPage;
}
