import 'package:equatable/equatable.dart';

/// Stock buckets, decided by the server with the web panel's limits. [key] is what the API calls it.
enum StockStatus {
  inStock('in_stock', 'In Stock'),
  lowStock('low_stock', 'Low Stock'),
  outOfStock('out_of_stock', 'Out Of Stock');

  const StockStatus(this.key, this.label);
  final String key;
  final String label;
}

/// What the vendor gets for one piece and how the customer's price is made up.
class InventoryPrice extends Equatable {
  const InventoryPrice({required this.youGet, required this.selling, required this.charge, required this.customer});
  final double youGet;
  final double selling;
  final double charge;
  final double customer;

  @override
  List<Object?> get props => [youGet, selling, charge, customer];
}

/// One variant and its stock.
class InventoryItem extends Equatable {
  const InventoryItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.sku,
    required this.qty,
    required this.status,
    this.price,
  });

  final int id;
  final int productId;
  final String name;
  final String sku;
  final int qty;
  final StockStatus status;
  final InventoryPrice? price;

  @override
  List<Object?> get props => [id, productId, name, sku, qty, status, price];
}

class InventoryPageData {
  const InventoryPageData({
    required this.items,
    required this.total,
    required this.counts,
    required this.page,
    required this.lastPage,
  });
  final List<InventoryItem> items;

  /// Variants matching the search, whatever the stock filter is; [counts] splits them.
  final int total;
  final Map<StockStatus, int> counts;
  final int page;
  final int lastPage;
}
