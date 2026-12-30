import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/return_order.dart';

class ReturnsRemoteDataSource {
  const ReturnsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<ReturnsPageData> list({
    required ReturnTab tab,
    String search = '',
    bool byCharge = false,
    int page = 1,
  }) async {
    final data = _data((await _api.get(ApiConstants.returns, query: {
      'tab': tab.key,
      'page': page,
      if (byCharge) 'sort': 'charge_desc',
      if (search.trim().isNotEmpty) 'search': search.trim(),
    }))
        .data);
    final counts = data['counts'] is Map ? data['counts'] as Map : const {};
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return ReturnsPageData(
      items: [for (final r in _rows(data['returns'])) _order(r)],
      counts: {for (final t in ReturnTab.values) t: _int(counts[t.key])},
      charge: _double(data['charge']),
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
    );
  }

  Future<ReturnDetail> detail(Object id) async {
    final r = _data((await _api.get(ApiConstants.returnOf(id))).data)['return'];
    if (r is! Map) throw const ServerException('Unexpected response from the server.');
    final price = r['price'];
    return ReturnDetail(
      summary: _order(r),
      approvedAt: _text(r['approved_at'], '-'),
      arrived: r['arrived'] == true,
      options: _text(r['options']),
      sku: _text(r['sku'], '-'),
      qcStatus: r['qc_status'] as String?,
      qcNotes: r['qc_notes'] as String?,
      price: price is Map
          ? ReturnPrice(
              youGet: _double(price['you_get']),
              selling: _double(price['selling']),
              charge: _double(price['charge']),
              customer: _double(price['customer']),
            )
          : null,
      steps: [for (final s in _rows(r['steps'])) ReturnStep(_text(s['label']), s['at'] as String?)],
    );
  }

  ReturnOrder _order(Map<dynamic, dynamic> r) => ReturnOrder(
        id: _int(r['id']),
        orderNumber: _text(r['order_number'], '-'),
        product: _text(r['product']),
        image: r['image'] as String?,
        qty: _int(r['qty']),
        returnedQty: _int(r['returned_qty']),
        reason: _text(r['reason']),
        approvedOn: _text(r['approved_on'], '-'),
        charge: _double(r['charge']),
      );

  Map<dynamic, dynamic> _data(Object? body) {
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw ServerException(
        body is Map && body['success'] != true
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
    }
    return body['data'] as Map;
  }

  Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];
  String _text(Object? v, [String empty = '']) => v == null || '$v'.isEmpty ? empty : '$v';
  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  double _double(Object? v) => (v as num?)?.toDouble() ?? 0;
}
