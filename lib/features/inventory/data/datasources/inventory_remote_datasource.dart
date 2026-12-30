import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/inventory_item.dart';

class InventoryRemoteDataSource {
  const InventoryRemoteDataSource(this._api);
  final ApiClient _api;

  /// [sort] is the API's key: qty_asc, qty_desc or null for the usual order.
  Future<InventoryPageData> list({String search = '', StockStatus? status, String? sort, int page = 1}) async {
    final res = await _api.get(ApiConstants.inventory, query: {
      'page': page,
      if (status != null) 'status': status.key,
      if (sort != null) 'sort': sort,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    });
    final body = res.data;
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw ServerException(
        body is Map && body['success'] != true
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
    }
    final data = body['data'] as Map;
    final counts = data['counts'] is Map ? data['counts'] as Map : const {};
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return InventoryPageData(
      items: [
        for (final r in data['items'] is List ? data['items'] as List : const [])
          if (r is Map) _item(r),
      ],
      total: _int(counts['all']),
      counts: {for (final s in StockStatus.values) s: _int(counts[s.key])},
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
    );
  }

  InventoryItem _item(Map<dynamic, dynamic> r) {
    final price = r['price'];
    return InventoryItem(
      id: _int(r['id']),
      productId: _int(r['product_id']),
      name: '${r['name'] ?? ''}',
      sku: '${r['sku'] ?? ''}',
      qty: _int(r['qty']),
      status: StockStatus.values.firstWhere((s) => s.key == r['status'], orElse: () => StockStatus.outOfStock),
      price: price is Map
          ? InventoryPrice(
              youGet: _double(price['you_get']),
              selling: _double(price['selling']),
              charge: _double(price['charge']),
              customer: _double(price['customer']),
            )
          : null,
    );
  }

  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  double _double(Object? v) => (v as num?)?.toDouble() ?? 0;
}
