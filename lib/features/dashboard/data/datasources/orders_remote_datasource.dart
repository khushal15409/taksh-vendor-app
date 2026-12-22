import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../orders/domain/entities/order.dart';
import '../../domain/entities/vendor_order.dart';
import '../order_mappers.dart';

/// One page of orders.
class OrdersPage {
  const OrdersPage({required this.orders, required this.page, required this.lastPage});
  final List<VendorOrder> orders;
  final int page;
  final int lastPage;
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
  }) async {
    final res = await _api.get(ApiConstants.orders, query: {
      'status': tabKey(status),
      'page': page,
      'per_page': 20,
      'delivery': delivery,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    });
    final data = _data(res.data);
    final rows = data['orders'] is List ? data['orders'] as List : const [];
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return OrdersPage(
      orders: [for (final r in rows) if (r is Map) vendorOrderFromApi(Map<String, dynamic>.from(r))],
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
    );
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
