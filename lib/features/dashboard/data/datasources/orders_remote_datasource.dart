import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../orders/domain/entities/order.dart';
import '../../domain/entities/vendor_order.dart';
import '../order_mappers.dart';

/// One page of orders.
class OrdersPage {
  const OrdersPage({
    required this.orders,
    required this.page,
    required this.lastPage,
    this.total = 0,
    this.youGet = 0,
  });
  final List<VendorOrder> orders;
  final int page;
  final int lastPage;

  /// For the whole filter (not just this page): how many orders, and what the shop gets for them.
  final int total;
  final double youGet;
}

/// Tab counts of the Orders page: per status (including "all") and per delivery kind.
class OrderCounts {
  const OrderCounts({required this.byStatus, required this.standard, required this.quick});
  final Map<String, int> byStatus;
  final int standard;
  final int quick;
  int of(String key) => byStatus[key] ?? 0;
}

class OrdersRemoteDataSource {
  const OrdersRemoteDataSource(this._api);
  final ApiClient _api;

  Future<Map<OrderStatus, int>> counts({String delivery = 'all'}) async {
    final res = await _api.get(ApiConstants.orderCounts, query: {'delivery': delivery});
    final c = _data(res.data)['counts'];
    final map = c is Map ? c : const {};
    return {
      for (final s in OrderStatus.values) s: (map[tabKey(s)] is num) ? (map[tabKey(s)] as num).toInt() : 0,
    };
  }

  Future<OrdersPage> list({
    required OrderStatus status,
    String search = '',
    int page = 1,
    String delivery = 'all',
    String date = '',
    String sort = '',
  }) =>
      listByKey(status: tabKey(status), search: search, page: page, delivery: delivery, date: date, sort: sort);

  /// [status] is the API's tab key: all, received, accepted, ready, on_the_way, delivered, cancelled.
  Future<OrdersPage> listByKey({
    required String status,
    String search = '',
    int page = 1,
    String delivery = 'all',
    String date = '',
    String sort = '',
  }) async {
    final res = await _api.get(ApiConstants.orders, query: {
      if (date.isNotEmpty) 'date': date,
      if (sort.isNotEmpty) 'sort': sort,
      'status': status,
      'page': page,
      'per_page': 20,
      'delivery': delivery,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    });
    final data = _data(res.data);
    final rows = data['orders'] is List ? data['orders'] as List : const [];
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    final sum = data['summary'] is Map ? data['summary'] as Map : const {};
    return OrdersPage(
      orders: [for (final r in rows) if (r is Map) vendorOrderFromApi(Map<String, dynamic>.from(r))],
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
      total: (sum['orders_shown'] as num?)?.toInt() ?? 0,
      youGet: (sum['you_get'] as num?)?.toDouble() ?? 0,
    );
  }

  Future<OrderCounts> fullCounts({String delivery = 'all'}) async {
    final res = await _api.get(ApiConstants.orderCounts, query: {'delivery': delivery});
    final d = _data(res.data);
    final c = d['counts'] is Map ? d['counts'] as Map : const {};
    final dc = d['delivery_counts'] is Map ? d['delivery_counts'] as Map : const {};
    return OrderCounts(
      byStatus: {for (final e in c.entries) '${e.key}': (e.value as num?)?.toInt() ?? 0},
      standard: (dc['standard'] as num?)?.toInt() ?? 0,
      quick: (dc['quick'] as num?)?.toInt() ?? 0,
    );
  }

  /// A short-lived link that opens the shipping label PDF in the browser.
  Future<String> labelLink(Object id) async {
    final res = await _api.post(ApiConstants.orderLabelLink(id));
    final url = _data(res.data)['url'];
    if (url is! String || url.isEmpty) throw const ServerException('Could not get the label.');
    return url;
  }

  Future<OrderEntity> detail(Object id) async {
    final res = await _api.get(ApiConstants.orderOf(id));
    final o = _data(res.data)['order'];
    if (o is! Map) throw const ServerException('Unexpected response from the server.');
    return orderEntityFromApi(Map<String, dynamic>.from(o));
  }

  Future<void> accept(Object id) async => _done(await _api.post(ApiConstants.orderAccept(id)));

  Future<void> reject(Object id) async => _done(await _api.post(ApiConstants.orderReject(id)));

  Future<void> uploadImages(Object id, List<String> paths) async {
    final form = FormData();
    for (final p in paths) {
      form.files.add(MapEntry('images[]', await MultipartFile.fromFile(p)));
    }
    _done(await _api.post(ApiConstants.orderImages(id), data: form, timeout: ApiConstants.uploadTimeout));
  }

  Future<void> assignQr(Object id, String qr) async =>
      _done(await _api.post(ApiConstants.orderQr(id), data: {'qr_code': qr}));

  Future<void> readyToShip(Object id) async => _done(await _api.post(ApiConstants.orderReady(id)));

  /// The API envelope's `data`.
  Map<String, dynamic> _data(dynamic body) {
    if (body is! Map || body['success'] != true) {
      throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
    }
    final d = body['data'];
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }

  void _done(Response<dynamic> res) {
    final body = res.data;
    if (body is! Map || body['success'] != true) {
      throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
    }
  }
}
