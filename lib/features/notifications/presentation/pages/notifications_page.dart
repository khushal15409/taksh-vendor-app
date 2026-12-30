import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/vendor_notification.dart';
import '../bloc/notifications_cubit.dart';

/// The shop's notifications: the same page as the vendor web panel's Notifications, live from the API.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<NotificationsCubit>()..refresh(), child: const _NotificationsView());
  }
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  final _scroll = ScrollController();

  NotificationsCubit get _cubit => context.read<NotificationsCubit>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _cubit.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _say(Future<String?> action) async {
    final message = await action;
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickOrder(NotificationsState s) async {
    final i = await showTkFilterSheet(
      context,
      title: 'Sort',
      options: const ['Newest first', 'Oldest first'],
      selected: s.oldestFirst ? 1 : 0,
    );
    if (i != null && mounted) _cubit.sort(oldestFirst: i == 1);
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Notifications',
      subtitle: 'Stay updated with your orders, products and payouts',
      route: AppRoutes.notifications,
      isRoot: true,
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: TkStickyCountsList(
            name: 'notifications',
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            counts: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: StatusPillGrid(
                columns: 3,
                labels: [for (final f in NotificationFilter.values) f.label],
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
                counts: [for (final f in NotificationFilter.values) s.counts[f] ?? 0],
                selected: s.filter.index,
                onChanged: (i) => _cubit.show(NotificationFilter.values[i]),
              ),
            ),
            children: [
              TkSearchBar(
                hint: 'Search notifications',
                onChanged: _cubit.search,
                filterActive: s.oldestFirst,
                onFilter: () => _pickOrder(s),
              ),
              if (s.unread > 0)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: s.markingAll ? null : () => _say(_cubit.markAllRead()),
                    child: const Text('Mark all as read'),
                  ),
                )
              else
                const SizedBox(height: 12),
              ..._rows(s),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _rows(NotificationsState s) {
    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    if (s.loading && s.items.isEmpty) return const [spinner];
    final retry = Padding(
      padding: const EdgeInsets.only(top: 24),
      child: TkLoadOrRetry(error: s.error, onRetry: _cubit.refresh),
    );
    if (s.items.isEmpty) return [s.error != null ? retry : _empty(s)];
    return [
      for (final n in s.items) _tile(n, busy: s.markingAll || s.busy.contains(n.id)),
      // What is already on screen stays when the next page or a refresh fails.
      if (s.error != null)
        retry
      else if (s.loadingMore)
        spinner
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
    ];
  }

  Widget _empty(NotificationsState s) {
    final searching = s.query.trim().isNotEmpty;
    final unreadFilter = !searching && s.filter == NotificationFilter.unread;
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
          const SizedBox(height: 4),
          Text(
            searching
                ? 'Nothing matches your search.'
                : unreadFilter
                ? 'No unread notifications right now.'
                : "We'll let you know when something needs your attention.",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }

  Widget _tile(VendorNotification n, {required bool busy}) {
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
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      n.timeAgo,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    if (unread)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: busy ? null : () => _say(_cubit.markRead(n.id)),
                        child: Text(
                          'Mark as read',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: busy ? AppColors.slate500 : AppColors.primary,
                          ),
                        ),
                      ),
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
