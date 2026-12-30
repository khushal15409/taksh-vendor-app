import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/supply.dart';

class SuppliesRemoteDataSource {
  const SuppliesRemoteDataSource(this._api);
  final ApiClient _api;

  Future<SupplyRequestsPage> requests({
    required SupplyStage stage,
    String search = '',
    DateTime? from,
    DateTime? to,
    int page = 1,
  }) async {
    final body = _body(await _api.get(ApiConstants.supplies, query: {
      'stage': stage.key,
      'page': page,
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (from != null) 'from': _ymd(from),
      if (to != null) 'to': _ymd(to),
    }));
    final data = _data(body);
    final counts = data['counts'] is Map ? data['counts'] as Map : const {};
    return SupplyRequestsPage(
      requests: [for (final r in _rows(data['requests'])) _request(r)],
      counts: {for (final s in SupplyStage.values) s: _int(counts[s.key])},
      page: _page(data, 'current_page', page),
      lastPage: _page(data, 'last_page', 1),
    );
  }

  Future<SupplyStockPage> stock({int page = 1}) async {
    final data = _data(_body(await _api.get(ApiConstants.supplyStock, query: {'page': page})));
    return SupplyStockPage(
      rows: [
        for (final r in _rows(data['stock']))
          StockRow(
            date: '${r['date'] ?? ''}',
            item: '${r['item'] ?? ''}',
            opening: _int(r['opening']),
            cameIn: _int(r['came_in']),
            total: _int(r['total']),
            used: _int(r['used']),
            left: _int(r['left']),
          ),
      ],
      page: _page(data, 'current_page', page),
      lastPage: _page(data, 'last_page', 1),
    );
  }

  /// The actions answer with the message to show.
  Future<String> send({required List<NewSupplyLine> lines, String? slipPath}) async {
    final form = FormData();
    for (final (i, l) in lines.indexed) {
      form.fields.addAll([
        MapEntry('items[$i][item]', l.item),
        MapEntry('items[$i][qty]', '${l.qty}'),
        MapEntry('items[$i][rate]', '${l.rate}'),
        MapEntry('items[$i][description]', l.description),
      ]);
    }
    if (slipPath != null) form.files.add(MapEntry('payment_slip', await MultipartFile.fromFile(slipPath)));
    return _message(await _api.post(ApiConstants.supplies, data: form, timeout: ApiConstants.uploadTimeout));
  }

  Future<String> markReceived(int id) async => _message(await _api.post(ApiConstants.supplyReceived(id)));

  Future<String> addMessage(int id, String text) async =>
      _message(await _api.post(ApiConstants.supplyMessages(id), data: {'message': text}));

  SupplyRequest _request(Map<dynamic, dynamic> r) => SupplyRequest(
        id: _int(r['id']),
        number: '${r['number'] ?? ''}',
        date: '${r['date'] ?? ''}',
        lines: [
          for (final l in _rows(r['items']))
            SupplyLine(item: '${l['item'] ?? ''}', qty: _int(l['qty']), sent: _int(l['sent'])),
        ],
        totalItems: _int(r['total_items']),
        totalAmount: (r['total_amount'] as num?)?.toDouble() ?? 0,
        status: '${r['status'] ?? ''}',
        statusLabel: '${r['status_label'] ?? ''}',
        canReceive: r['can_receive'] == true,
        receivedOn: r['received_on'] as String?,
        messages: [
          for (final m in _rows(r['messages'])) SupplyMessage(from: '${m['from'] ?? ''}', text: '${m['message'] ?? ''}'),
        ],
      );

  Map<dynamic, dynamic> _body(Response<dynamic> res) {
    final body = res.data;
    if (body is! Map) throw const ServerException('Unexpected response from the server.');
    if (body['success'] != true) throw ServerException('${body['message'] ?? 'Request failed'}');
    return body;
  }

  Map<dynamic, dynamic> _data(Map<dynamic, dynamic> body) {
    final data = body['data'];
    if (data is! Map) throw const ServerException('Unexpected response from the server.');
    return data;
  }

  String _message(Response<dynamic> res) => '${_body(res)['message'] ?? 'Done'}';

  int _page(Map<dynamic, dynamic> data, String key, int fallback) =>
      data['pagination'] is Map ? ((data['pagination'] as Map)[key] as num?)?.toInt() ?? fallback : fallback;

  Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];
  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  String _ymd(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
}
