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
  late List<VendorNotification> _items;
  int _filter = 0;
  int _order = 0;
  String _query = '';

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
    final q = _query.trim().toLowerCase();
    var list = _items
        .where((n) {
          if (_filter == 1) return !n.isRead;
          if (_filter == 2) return n.isRead;
          return true;
        })
        .where(
          (n) =>
              n.title.toLowerCase().contains(q) ||
              n.message.toLowerCase().contains(q),
        )
        .toList();
    if (_order == 1) list = list.reversed.toList();

    return TkScaffold(
      title: 'Notifications',
      subtitle: 'Stay updated with your orders, products and payouts',
      route: AppRoutes.notifications,
      isRoot: true,
      body: TkStickyCountsList(
        name: 'notifications',
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        counts: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StatusPillGrid(
            columns: 3,
            labels: const ['All', 'Unread', 'Read'],
            icons: const [
              Icons.notifications_none,
              Icons.mark_email_unread_outlined,
              Icons.drafts_outlined,
            ],
            colors: const [
              Color(0xFF2563EB),
              Color(0xFFDB2777),
              Color(0xFF16A34A),
            ],
            counts: [_items.length, _unread, _items.length - _unread],
            selected: _filter,
            onChanged: (i) => setState(() => _filter = i),
          ),
        ),
        children: [
          TkSearchBar(
            hint: 'Search notifications',
            onChanged: (v) => setState(() => _query = v),
            filterActive: _order != 0,
            onFilter: () async {
              final i = await showTkFilterSheet(
                context,
                title: 'Sort',
                options: const ['Newest first', 'Oldest first'],
                selected: _order,
              );
              if (i != null && mounted) setState(() => _order = i);
            },
          ),
          if (_unread > 0)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _markAll,
                child: const Text('Mark all as read'),
              ),
            ),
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
          const Icon(
            Icons.notifications_none,
            size: 48,
            color: Color(0xFFCBD5E1),
          ),
          const SizedBox(height: 14),
          Text(
            unreadFilter ? "You're all caught up" : 'No notifications',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.slate700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(VendorNotification n) {
    final unread = !n.isRead;
    final title = n.title.toLowerCase();
    final icon = title.contains('order')
        ? Icons.shopping_bag_outlined
        : title.contains('product')
        ? Icons.inventory_2_outlined
        : title.contains('stock')
        ? Icons.all_inbox_outlined
        : title.contains('payout')
        ? Icons.account_balance_wallet_outlined
        : title.contains('return')
        ? Icons.assignment_return_outlined
        : Icons.star_outline_rounded;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: unread ? const Color(0xFFB9DFFF) : AppColors.borderSoft,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 23, color: AppColors.primary),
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
                      child: Text(
                        n.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.slate900,
                        ),
                      ),
                    ),
                    if (unread)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.only(top: 5),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  n.message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.slate700,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      n.timeAgo,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    if (unread) ...[
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => _markRead(n.id),
                        child: const Text(
                          'Mark as read',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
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
