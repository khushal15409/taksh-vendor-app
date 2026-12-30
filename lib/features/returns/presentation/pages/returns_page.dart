import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../domain/entities/return_order.dart';
import '../bloc/returns_cubit.dart';

/// Items customers sent back: the same page as the vendor web panel's Return Orders, live from the API.
class ReturnsPage extends StatelessWidget {
  const ReturnsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ReturnsCubit>()..refresh(),
      child: const _ReturnsView(),
    );
  }
}

class _ReturnsView extends StatefulWidget {
  const _ReturnsView();

  @override
  State<_ReturnsView> createState() => _ReturnsViewState();
}

class _ReturnsViewState extends State<_ReturnsView> {
  final _scroll = ScrollController();

  ReturnsCubit get _cubit => context.read<ReturnsCubit>();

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

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Return Orders',
      route: AppRoutes.returns,
      isRoot: true,
      body: BlocBuilder<ReturnsCubit, ReturnsState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: TkStickyCountsList(
            name: 'returns',
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 24),
            // "On the way" and "Back with you" also switch the list below.
            counts: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: StatusPillGrid(
                columns: 2,
                labels: const ['On the way', 'Back with you', 'Returns shown', 'Return charge on these'],
                icons: const [Icons.local_shipping_outlined, Icons.inventory_2_outlined, Icons.keyboard_return, Icons.currency_rupee],
                colors: const [AppColors.info, AppColors.success, AppColors.returns, AppColors.danger],
                counts: [
                  s.counts[ReturnTab.onTheWay] ?? 0,
                  s.counts[ReturnTab.returned] ?? 0,
                  s.counts[s.tab] ?? 0,
                  rupees(s.charge),
                ],
                selected: s.tab.index,
                onChanged: (i) {
                  if (i < ReturnTab.values.length) _cubit.showTab(ReturnTab.values[i]);
                },
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TkSearchBar(
                  hint: 'Search by order or product',
                  onChanged: _cubit.search,
                  filterActive: s.byCharge,
                  onFilter: () async {
                    final i = await showTkFilterSheet(context,
                        title: 'Sort returns',
                        options: const ['Default', 'Return charge: high to low'],
                        selected: s.byCharge ? 1 : 0);
                    if (i != null && mounted) _cubit.sort(byCharge: i == 1);
                  },
                ),
              ),
              ..._rows(s),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _rows(ReturnsState s) {
    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    if (s.loading && s.items.isEmpty) return const [spinner];
    if (s.error != null) {
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Column(
            children: [
              Text(s.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.slate500)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _cubit.refresh, child: const Text('Try again')),
            ],
          ),
        ),
      ];
    }
    if (s.items.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: TkEmptyState(message: s.query.trim().isEmpty ? s.tab.emptyText : 'No return matches that search'),
        ),
      ];
    }
    return [
      for (final r in s.items)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: _ReturnCard(item: r),
        ),
      if (s.loadingMore)
        spinner
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
    ];
  }
}

class _ReturnCard extends StatelessWidget {
  const _ReturnCard({required this.item});
  final ReturnOrder item;

  @override
  Widget build(BuildContext context) {
    final reason = item.reason.isEmpty
        ? '-'
        : (item.reason.length > 45 ? '${item.reason.substring(0, 45)}...' : item.reason);
    return TkCard(
      onTap: () => context.push(AppRoutes.returnDetailOf(item.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OrderThumb(url: item.image, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Text(item.orderNumber,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              ),
              Text('Qty ${item.qtyText}', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
            ],
          ),
          const SizedBox(height: 4),
          Text(item.product, style: const TextStyle(fontSize: 13, color: AppColors.slate700)),
          const SizedBox(height: 8),
          Text('Reason: $reason', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          const SizedBox(height: 2),
          Text('Approved ${item.approvedOn}', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Expanded(
                child: Text('Return charge', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate500)),
              ),
              Text(
                item.charge > 0 ? '-${rupees(item.charge)}' : '-',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push(AppRoutes.returnDetailOf(item.id)),
              child: const Text('View'),
            ),
          ),
        ],
      ),
    );
  }
}
