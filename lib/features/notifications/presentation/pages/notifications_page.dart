import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/notifications_mock.dart';
import '../../domain/entities/vendor_notification.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const List<String> _filters = <String>['All', 'Unread', 'Read'];

  late List<VendorNotification> _items;
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    _items = List<VendorNotification>.of(kMockNotifications);
  }

  int get _unread => _items.where((n) => !n.isRead).length;

  void _markRead(int id) {
    setState(() {
      _items = [for (final n in _items) n.id == id ? n.markRead() : n];
    });
  }

  void _markAll() {
    setState(() {
      _items = [for (final n in _items) n.markRead()];
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _items.where((n) {
      if (_filter == 1) return !n.isRead;
      if (_filter == 2) return n.isRead;
      return true;
    }).toList();

    return TkScaffold(
      title: 'Notifications',
      route: AppRoutes.notifications,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          TkTabPills(
            labels: _filters,
            counts: [_items.length, _unread, _items.length - _unread],
            selected: _filter,
            onChanged: (i) => setState(() => _filter = i),
          ),
          if (_unread > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _markAll,
                  style: TextButton.styleFrom(minimumSize: const Size(0, 30), padding: const EdgeInsets.symmetric(horizontal: 6)),
                  child: const Text('Mark all as read', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          const SizedBox(height: 6),
          if (list.isEmpty) _empty() else for (final n in list) _tile(n),
        ],
      ),
    );
  }

  Widget _empty() {
    final unreadFilter = _filter == 1;
    return TkCard(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(Icons.notifications_none, size: 48, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 14),
          Text(unreadFilter ? "You're all caught up" : 'No notifications',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate700)),
          const SizedBox(height: 4),
          Text(
            unreadFilter ? 'No unread notifications right now.' : "We'll let you know when something needs your attention.",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }

  Widget _tile(VendorNotification n) {
    final unread = !n.isRead;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: unread ? const Color(0x4DF49A00) : const Color(0xFFEDF2F7)),
        boxShadow: const [BoxShadow(color: Color(0x0F0F172A), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: Color(0x1AF49A00), shape: BoxShape.circle),
            child: const Icon(Icons.notifications_none, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(n.title,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                    ),
                    if (unread)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 5),
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(n.message, style: const TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.4)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(n.timeAgo, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                    if (unread) ...[
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => _markRead(n.id),
                        child: const Text('Mark as read',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
