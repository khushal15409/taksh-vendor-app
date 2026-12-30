import 'package:equatable/equatable.dart';

class VendorNotification extends Equatable {
  const VendorNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeAgo,
    required this.isRead,
  });

  final int id;
  final String title;
  final String message;
  final String timeAgo;
  final bool isRead;

  VendorNotification markRead() =>
      VendorNotification(id: id, title: title, message: message, timeAgo: timeAgo, isRead: true);

  @override
  List<Object?> get props => [id, title, message, timeAgo, isRead];
}

enum NotificationFilter {
  all('all', 'All'),
  unread('unread', 'Unread'),
  read('read', 'Read');

  const NotificationFilter(this.key, this.label);
  final String key;
  final String label;
}

/// How many the shop has per tab, whatever is searched.
typedef NotificationCounts = Map<NotificationFilter, int>;

class NotificationsPageData {
  const NotificationsPageData({required this.items, required this.counts, required this.total});
  final List<VendorNotification> items;
  final NotificationCounts counts;

  /// Of this tab and search, over all pages.
  final int total;
}
