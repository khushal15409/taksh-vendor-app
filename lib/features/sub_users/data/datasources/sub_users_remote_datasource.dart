import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/sub_user.dart';

/// /api/vendor/app/sub-users: the same pages as the vendor web panel's Sub Users.
class SubUsersRemoteDataSource {
  const SubUsersRemoteDataSource(this._api);
  final ApiClient _api;

  Future<SubUsersData> list() async {
    final data = _data((await _api.get(ApiConstants.subUsers)).data);
    return SubUsersData(users: [for (final u in _rows(data['sub_users'])) _user(u)], sections: _sections(data));
  }

  /// The form's data: a blank form when [id] is null.
  Future<SubUserFormData> form(String? id) async {
    final data = _data((await _api.get(id == null ? ApiConstants.subUserOptions : ApiConstants.subUserOf(id))).data);
    if (id == null) return SubUserFormData(sections: _sections(data));
    return SubUserFormData(sections: _sections(data), user: _user(_map(data['sub_user'])));
  }

  /// Adds (no [id]) or saves; answers with the server's message.
  Future<String> save(SubUserDraft d, {String? id}) async {
    final body = {
      'name': d.name,
      'mobile': d.mobile,
      'email': d.email,
      'is_active': d.active,
      'permissions': d.permissions,
    };
    final res = id == null ? await _api.post(ApiConstants.subUsers, data: body) : await _api.put(ApiConstants.subUserOf(id), data: body);
    return _message(res.data);
  }

  Future<(SubUser, String)> setActive(int id, {required bool active}) async {
    final body = (await _api.post(ApiConstants.subUserToggle(id), data: {'is_active': active})).data;
    return (_user(_map(_data(body)['sub_user'])), _message(body));
  }

  Future<String> remove(int id) async => _message((await _api.delete(ApiConstants.subUserOf(id))).data);

  SubUser _user(Map<dynamic, dynamic> u) => SubUser(
        id: (u['id'] as num?)?.toInt() ?? 0,
        name: '${u['name'] ?? ''}',
        mobile: '${u['mobile'] ?? ''}',
        email: '${u['email'] ?? ''}',
        active: u['is_active'] == true,
        permissions: u['permissions'] is List ? [for (final p in u['permissions'] as List) '$p'] : const [],
      );

  List<PermissionSection> _sections(Map<dynamic, dynamic> data) =>
      [for (final s in _rows(data['sections'])) PermissionSection('${s['key']}', '${s['label']}', '${s['hint'] ?? ''}')];

  Map<dynamic, dynamic> _map(Object? v) => v is Map ? v : throw const ServerException('Unexpected response from the server.');

  Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];

  Map<dynamic, dynamic> _data(Object? body) {
    _message(body);
    return _map((body as Map)['data']);
  }

  /// The message of a good answer; anything else is an error.
  String _message(Object? body) {
    if (body is Map && body['success'] == true) return '${body['message'] ?? ''}';
    throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
  }
}
