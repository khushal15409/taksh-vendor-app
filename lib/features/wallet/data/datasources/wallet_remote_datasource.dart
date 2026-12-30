import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/wallet_entry.dart';

/// /api/vendor/app/wallet: the same lists, sums and papers as the vendor web panel's Wallet page.
class WalletRemoteDataSource {
  const WalletRemoteDataSource(this._api);
  final ApiClient _api;

  Future<WalletPageData> list(WalletList list, WalletFilter filter, {int page = 1}) async {
    final custom = filter.range == WalletRange.custom;
    final search = filter.search.trim();
    final data = _data((await _api.get(ApiConstants.wallet, query: {
      'tab': list.tab,
      if (list.sub != null) 'sub': list.sub,
      'range': filter.range.key,
      if (custom && filter.from != null) 'from': _day(filter.from!),
      if (custom && filter.to != null) 'to': _day(filter.to!),
      if (list.hasOrders && filter.type != null) 'type': filter.type,
      if (filter.status != null) 'status': filter.status,
      if (list.hasOrders && search.isNotEmpty) 'q': search,
      'page': page,
    }))
        .data);
    final sum = _map(data['summary']);
    final counts = _map(data['counts']);
    final pg = _map(data['pagination']);
    return WalletPageData(
      items: [for (final r in _rows(data['items'])) _entry(r)],
      summary: WalletSummary(
        pending: _double(sum['pending']),
        balance: _double(sum['balance']),
        withdrawn: _double(sum['withdrawn']),
        waiting: _double(sum['waiting']),
        lifetime: _double(sum['lifetime']),
        waitingRequests: _int(sum['waiting_requests']),
      ),
      counts: {for (final e in counts.entries) '${e.key}': _int(e.value)},
      taxMonths: [for (final m in _rows(data['tax_months'])) TaxMonth('${m['value']}', '${m['label']}')],
      companyReady: data['company_ready'] == true,
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
      total: _int(pg['total']),
    );
  }

  /// Asks admin for a withdrawal; returns what the server says about it.
  Future<String> withdraw(String amount, String note) async {
    final body = (await _api.post(ApiConstants.walletRequests, data: {
      'amount': amount,
      if (note.trim().isNotEmpty) 'note': note.trim(),
    }))
        .data;
    _data(body);
    return '${(body as Map)['message']}';
  }

  /// Short-lived links that open the papers in the browser.
  Future<String> receiptLink(int orderId) => _link(ApiConstants.walletReceiptLink, {'order_id': orderId});

  Future<String> taxLink(String month, {required bool excel}) =>
      _link(ApiConstants.walletTaxLink, {'month': month, 'format': excel ? 'excel' : 'pdf'});

  Future<String> _link(String path, Map<String, dynamic> query) async {
    final url = _data((await _api.get(path, query: query)).data)['url'];
    if (url is! String || url.isEmpty) throw const ServerException('Could not get the file.');
    return url;
  }

  WalletEntry _entry(Map<dynamic, dynamic> r) {
    final badge = _map(r['badge']);
    return WalletEntry(
      title: '${r['title'] ?? ''}',
      when: '${r['when'] ?? ''}',
      amount: _double(r['amount']),
      badge: '${badge['text'] ?? ''}',
      tone: WalletTone.values.asNameMap()['${badge['tone']}'] ?? WalletTone.slate,
      orderNumber: _text(r['order_number']),
      deliveryType: _text(r['delivery_type']),
      detail: _text(r['detail']),
      receiptOrderId: (r['receipt_order_id'] as num?)?.toInt(),
    );
  }

  Map<dynamic, dynamic> _data(Object? body) {
    if (body is! Map || body['success'] != true) {
      throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
    }
    return _map(body['data']);
  }

  String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  Map<dynamic, dynamic> _map(Object? v) => v is Map ? v : const {};
  Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];
  String? _text(Object? v) => v == null || '$v'.isEmpty ? null : '$v';
  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  double _double(Object? v) => (v as num?)?.toDouble() ?? 0;
}
