import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/tickets_cubit.dart';
import '../widgets/ticket_status_badge.dart';

/// The shop's tickets with the Taksh team: the same page as the vendor web panel's Support, live from the API.
class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<TicketsCubit>()..refresh(), child: const _SupportView());
  }
}

class _SupportView extends StatefulWidget {
  const _SupportView();

  @override
  State<_SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<_SupportView> {
  final _scroll = ScrollController();

  TicketsCubit get _cubit => context.read<TicketsCubit>();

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

  Future<void> _pickCategory(TicketsState s) async {
    final i = await showTkFilterSheet(
      context,
      title: 'Category',
      options: ['All categories', for (final c in s.categories) c.label],
      selected: s.categories.indexWhere((c) => c.key == s.category) + 1,
    );
    if (i != null && mounted) _cubit.showCategory(i == 0 ? '' : s.categories[i - 1].key);
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Support',
      route: AppRoutes.support,
      isRoot: true,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.ticketCreate),
        icon: const Icon(Icons.add),
        label: const Text('Ask for help'),
      ),
      body: BlocBuilder<TicketsCubit, TicketsState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: TkStickyCountsList(
            name: 'support',
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 90),
            counts: TkTabPills(
              labels: [for (final f in TicketFilter.values) f.label],
              counts: [for (final f in TicketFilter.values) s.counts[f] ?? 0],
              icons: const [Icons.apps, Icons.mark_email_unread_outlined, Icons.check_circle_outline],
              iconColors: const [Color(0xFF2563EB), Color(0xFF16A34A), Color(0xFF64748B)],
              selected: s.filter.index,
              onChanged: (i) => _cubit.show(TicketFilter.values[i]),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TkSearchBar(
                  hint: 'Search tickets',
                  onChanged: _cubit.search,
                  filterActive: s.category.isNotEmpty,
                  onFilter: () => _pickCategory(s),
                ),
              ),
              ..._rows(s),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _rows(TicketsState s) {
    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    if (s.loading && s.items.isEmpty) return const [spinner];
    if (s.error != null) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: TkLoadOrRetry(error: s.error, onRetry: _cubit.refresh),
        ),
      ];
    }
    if (s.items.isEmpty) {
      final nothingYet = s.filter == TicketFilter.all && s.category.isEmpty && s.query.trim().isEmpty;
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: TkEmptyState(
            icon: Icons.support_agent,
            message: '${nothingYet ? 'You have not asked us anything yet.' : 'Nothing here.'}\n'
                'Stuck on an order, a product or a payment? Raise a ticket and we will answer.',
          ),
        ),
      ];
    }
    return [
      for (final t in s.items) Padding(padding: const EdgeInsets.fromLTRB(16, 5, 16, 5), child: _TicketCard(ticket: t)),
      if (s.loadingMore)
        spinner
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
    ];
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return TkCard(
      onTap: () => context.push(AppRoutes.ticketDetailOf(t.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Ticket #${t.id}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate500)),
              ),
              TicketStatusBadge(t),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.folder_outlined, size: 14, color: AppColors.slate500),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  [
                    if (t.category.isNotEmpty) t.category,
                    if (t.order != null) 'Order ${t.order!.number}',
                    '${t.messagesCount} ${t.messagesCount == 1 ? 'message' : 'messages'}',
                  ].join(' \u00b7 '),
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Last activity ${t.lastActivity}', style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
        ],
      ),
    );
  }
}
