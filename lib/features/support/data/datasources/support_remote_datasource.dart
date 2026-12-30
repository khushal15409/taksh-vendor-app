import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/registration.dart' show PickedDoc;
import '../../domain/entities/ticket.dart';

/// /api/vendor/app/support: the same pages as the vendor web panel's Support.
class SupportRemoteDataSource {
  const SupportRemoteDataSource(this._api);
  final ApiClient _api;

  Future<TicketsPageData> list({
    required TicketFilter filter,
    String search = '',
    String category = '',
    int page = 1,
  }) async {
    final data = _data((await _api.get(ApiConstants.support, query: {
      'filter': filter.key,
      'page': page,
      if (category.isNotEmpty) 'category': category,
      if (search.trim().isNotEmpty) 'search': search.trim(),
    }))
        .data);
    final counts = data['counts'] is Map ? data['counts'] as Map : const {};
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return TicketsPageData(
      items: [for (final t in _rows(data['tickets'])) _ticket(t)],
      counts: {for (final f in TicketFilter.values) f: _int(counts[f.key])},
      categories: _categories(data['categories']),
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
    );
  }

  Future<TicketFormOptions> options(String? orderId) async {
    final data = _data((await _api.get(ApiConstants.supportOptions, query: {if (orderId != null) 'order': orderId})).data);
    return TicketFormOptions(categories: _categories(data['categories']), order: _order(data['order']));
  }

  Future<TicketDetail> detail(Object id) async => _detail((await _api.get(ApiConstants.supportOf(id))).data);

  /// Returns the new ticket's id and the server's message.
  Future<(int, String)> create(Map<String, String> fields, PickedDoc? file) async {
    final body = (await _api.post(ApiConstants.support, data: await _form(fields, file), timeout: ApiConstants.uploadTimeout)).data;
    return (_int(_data(body)['id']), _text((body as Map)['message']));
  }

  Future<(TicketDetail, String)> reply(Object id, String message, PickedDoc? file) async {
    final body = (await _api.post(ApiConstants.supportReply(id),
            data: await _form({'message': message}, file), timeout: ApiConstants.uploadTimeout))
        .data;
    return (_detail(body), _text((body as Map)['message']));
  }

  Future<(TicketDetail, String)> close(Object id) async {
    final body = (await _api.post(ApiConstants.supportClose(id))).data;
    return (_detail(body), _text((body as Map)['message']));
  }

  Future<FormData> _form(Map<String, String> fields, PickedDoc? file) async {
    final form = FormData.fromMap(fields);
    if (file != null) {
      form.files.add(MapEntry('attachment', await MultipartFile.fromFile(file.path, filename: file.name)));
    }
    return form;
  }

  TicketDetail _detail(Object? body) {
    final t = _data(body)['ticket'];
    if (t is! Map) throw const ServerException('Unexpected response from the server.');
    return TicketDetail(
      ticket: _ticket(t),
      openedAt: _text(t['opened_at']),
      messages: [
        for (final m in _rows(t['messages']))
          TicketMessage(
            mine: m['mine'] == true,
            text: _text(m['message']),
            time: _text(m['at']),
            attachmentName: m['attachment'] is Map ? _text((m['attachment'] as Map)['name']) : null,
            attachmentUrl: m['attachment'] is Map ? (m['attachment'] as Map)['url'] as String? : null,
          ),
      ],
    );
  }

  Ticket _ticket(Map<dynamic, dynamic> t) => Ticket(
        id: _int(t['id']),
        subject: _text(t['subject']),
        category: _text(t['category']),
        status: _text(t['status']),
        finished: t['finished'] == true,
        lastActivity: _text(t['last_activity']),
        messagesCount: _int(t['messages_count']),
        order: _order(t['order']),
      );

  TicketOrder? _order(Object? o) =>
      o is Map ? TicketOrder(id: _int(o['id']), number: _text(o['order_number']), placedOn: _text(o['placed_on'])) : null;

  List<TicketCategory> _categories(Object? v) => [for (final c in _rows(v)) TicketCategory(_text(c['key']), _text(c['label']))];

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
  String _text(Object? v) => '${v ?? ''}';
  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
}
