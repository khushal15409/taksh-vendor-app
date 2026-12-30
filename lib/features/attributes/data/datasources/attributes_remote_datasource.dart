import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/product_attribute.dart';

class AttributesRemoteDataSource {
  const AttributesRemoteDataSource(this._api);
  final ApiClient _api;

  Future<AttributesPageData> list({String search = '', bool descending = false, int page = 1}) async {
    final res = await _api.get(ApiConstants.attributes, query: {
      'page': page,
      if (descending) 'sort': 'name_desc',
      if (search.trim().isNotEmpty) 'search': search.trim(),
    });
    final data = _data(res.data);
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return AttributesPageData(
      items: [
        for (final r in _rows(data['attributes']))
          ProductAttribute(
            id: _int(r['id']),
            name: '${r['name'] ?? ''}',
            values: _texts(r['values']),
            valuesCount: _int(r['values_count']),
            categories: _texts(r['categories']),
          ),
      ],
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
      total: (pg['total'] as num?)?.toInt() ?? 0,
    );
  }

  /// The form's data: a blank form when [id] is null.
  Future<AttributeFormData> form({Object? id}) async {
    final res = await _api.get(id == null ? ApiConstants.attributeOptions : ApiConstants.attribute(id));
    final data = _data(res.data);
    final categories = [
      for (final r in _rows(data['categories']))
        AttributeCategory(id: _int(r['id']), name: '${r['name'] ?? ''}', parentId: (r['parent_id'] as num?)?.toInt()),
    ];
    if (id == null) return AttributeFormData(categories: categories);

    final a = data['attribute'];
    if (a is! Map) throw const ServerException('Unexpected response from the server.');
    return AttributeFormData(
      categories: categories,
      name: '${a['name'] ?? ''}',
      categoryIds: _ids(a['category_ids']),
      values: [
        for (final v in _rows(a['values']))
          AttributeValue(
            id: _int(v['id']),
            value: '${v['value'] ?? ''}',
            locked: v['locked'] == true,
            categoryIds: _ids(v['category_ids']),
          ),
      ],
    );
  }

  /// Adds (no [id]) or saves; answers with the server's message.
  Future<String> save(AttributeDraft d, {Object? id}) async {
    final common = {
      'name': d.name,
      'limit_to_categories': d.limitToCategories,
      'categories': d.categoryIds,
    };
    final res = id == null
        ? await _api.post(ApiConstants.attributes, data: {...common, 'values': d.newValues})
        : await _api.put(ApiConstants.attribute(id), data: {
            ...common,
            'existing_values': {for (final e in d.existing.entries) '${e.key}': e.value},
            'value_categories': {for (final e in d.valueCategories.entries) '${e.key}': e.value},
            'remove_values': d.removed,
            'new_values': d.newValues,
          });
    return _message(res.data);
  }

  Future<String> delete(Object id) async => _message((await _api.delete(ApiConstants.attribute(id))).data);

  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  List<String> _texts(Object? v) => [for (final x in v is List ? v : const []) '$x'];
  List<int> _ids(Object? v) => [for (final x in v is List ? v : const []) if (x is num) x.toInt()];
  Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];

  /// The API envelope's `data`.
  Map<String, dynamic> _data(dynamic body) {
    _check(body);
    final d = (body as Map)['data'];
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }

  String _message(dynamic body) {
    _check(body);
    return '${(body as Map)['message'] ?? 'Saved.'}';
  }

  void _check(dynamic body) {
    if (body is! Map || body['success'] != true) {
      throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
    }
  }
}
