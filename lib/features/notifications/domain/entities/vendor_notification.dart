class VendorNotification {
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
}
