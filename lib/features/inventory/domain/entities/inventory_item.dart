class InventoryItem {
  const InventoryItem({
    required this.productId,
    required this.name,
    required this.sku,
    required this.qty,
    required this.selling,
    required this.charge,
    required this.youGet,
  });

  final String productId;
  final String name;
  final String sku;
  final int qty;
  final double selling;
  final double charge;
  final double youGet;

  /// Same buckets as the web panel: 0 = Out Of Stock, 1-10 = Low Stock.
  String get status {
    if (qty <= 0) return 'Out Of Stock';
    if (qty <= 10) return 'Low Stock';
    return 'In Stock';
  }
}
