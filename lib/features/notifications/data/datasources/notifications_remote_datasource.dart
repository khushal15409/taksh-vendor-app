import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/vendor_notification.dart';

/// /api/vendor/app/notifications: the same page and bell count as the vendor web panel.
class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._api);
  final ApiClient _api;

  static const int perPage = 20;

  Future<NotificationsPageData> list({
    required NotificationFilter filter,
    String search = '',
    bool oldestFirst = false,
    int page = 1,
  }) async {
    final data = _data((await _api.get(ApiConstants.notifications, query: {
      'filter': filter.key,
      'page': page,
      'per_page': perPage,
      if (oldestFirst) 'sort': 'oldest',
      if (search.trim().isNotEmpty) 'search': search.trim(),
    }))
        .data);
    final rows = data['notifications'];
    return NotificationsPageData(
      items: [
        for (final n in rows is List ? rows.whereType<Map<dynamic, dynamic>>() : const <Map<dynamic, dynamic>>[])
          VendorNotification(
            id: _int(n['id']),
            title: '${n['title'] ?? ''}',
            message: '${n['message'] ?? ''}',
            timeAgo: '${n['time_ago'] ?? ''}',
            isRead: n['is_read'] == true,
          ),
      ],
      counts: _counts(data),
      total: data['pagination'] is Map ? _int((data['pagination'] as Map)['total']) : 0,
    );
  }

  Future<int> unreadCount() async => _int(_data((await _api.get(ApiConstants.notificationsUnread)).data)['unread_count']);

  Future<NotificationCounts> markRead(int id) async => _counts(_data((await _api.post(ApiConstants.notificationRead(id))).data));

  /// Also answers with the server's message.
  Future<(NotificationCounts, String)> markAllRead() async {
    final body = (await _api.post(ApiConstants.notificationsReadAll)).data;
    return (_counts(_data(body)), '${(body as Map)['message'] ?? ''}');
  }

  NotificationCounts _counts(Map<dynamic, dynamic> data) {
    final c = data['counts'] is Map ? data['counts'] as Map : const {};
    return {for (final f in NotificationFilter.values) f: _int(c[f.key])};
  }

  int _int(Object? v) => v is num ? v.toInt() : 0;

  Map<dynamic, dynamic> _data(Object? body) {
    if (body is Map && body['success'] == true && body['data'] is Map) return body['data'] as Map;
    throw ServerException(body is Map ? '${body['message'] ?? 'Request failed'}' : 'Unexpected response from the server.');
  }
}
