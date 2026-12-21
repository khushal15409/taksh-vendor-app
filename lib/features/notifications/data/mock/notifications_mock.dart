import '../../domain/entities/vendor_notification.dart';

const List<VendorNotification> kMockNotifications = <VendorNotification>[
  VendorNotification(id: 1, title: 'New order received', message: 'Order TKS-100542 worth \u20B91,249.00 is waiting for you to accept.', timeAgo: '5 minutes ago', isRead: false),
  VendorNotification(id: 2, title: 'Product approved', message: 'Your product "Aashirvaad Atta 5 kg" has been approved and is now live.', timeAgo: '1 hour ago', isRead: false),
  VendorNotification(id: 3, title: 'Low stock alert', message: 'Fortune Sunflower Oil 1 L is running low. Only 4 units left.', timeAgo: '3 hours ago', isRead: false),
  VendorNotification(id: 4, title: 'Payout processed', message: '\u20B926,400.00 has been sent to your HDFC bank account ending 4521.', timeAgo: 'Yesterday', isRead: true),
  VendorNotification(id: 5, title: 'Return request', message: 'Customer Priya Nair requested a return for order TKS-100521.', timeAgo: '2 days ago', isRead: true),
  VendorNotification(id: 6, title: 'New review', message: 'Rohan Mehta rated your shop 5 stars: "Quick delivery and fresh items."', timeAgo: '3 days ago', isRead: true),
];
