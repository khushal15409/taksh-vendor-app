import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/typedef.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../domain/entities/wallet_entry.dart';
import '../bloc/wallet_cubit.dart';
import '../widgets/wallet_filter_sheet.dart';
import '../widgets/withdraw_sheet.dart';

/// What the vendor has earned, what has landed and what was taken out: the same page as the vendor
/// web panel's Wallet, live from the API.
class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<WalletCubit>()..refresh(),
      child: const _WalletView(),
    );
  }
}

class _WalletView extends StatefulWidget {
  const _WalletView();

  @override
  State<_WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<_WalletView> {
  static const _tabs = ['pending', 'paid', 'withdrawals'];

  final _scroll = ScrollController();
  final _search = TextEditingController();

  /// A paper's link is being fetched.
  bool _opening = false;

  WalletCubit get _cubit => context.read<WalletCubit>();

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
    _search.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<T?> _sheet<T>(Widget child) => showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => child,
      );

  Future<void> _withdraw(WalletSummary summary) => _sheet<void>(
        WithdrawSheet(
          summary: summary,
          onSend: (amount, note) async {
            final (ok, message) = await _cubit.withdraw(amount, note);
            if (!ok) return message;
            if (mounted) _say(message);
            return null;
          },
        ),
      );

  Future<void> _openFilters(WalletState s) async {
    final picked = await _sheet<WalletFilter>(WalletFilterSheet(list: s.list, filter: s.filter));
    if (picked != null && mounted) await _cubit.apply(picked);
  }

  /// Papers open in the phone's browser / PDF viewer.
  Future<void> _open(ResultFuture<String> Function(WalletRepository repo) link) async {
    if (_opening) return;
    setState(() => _opening = true);
    String? error;
    final url = (await link(sl<WalletRepository>())).fold((f) {
      error = f.message;
      return null;
    }, (url) => url);
    if (url != null) {
      try {
        if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) error = 'Could not open the file.';
      } catch (_) {
        error = 'Could not open the file.';
      }
    }
    if (!mounted) return;
    setState(() => _opening = false);
    if (error != null) _say(error!);
  }

  Future<void> _tax(WalletState s, {required bool excel}) async {
    final months = s.data?.taxMonths ?? const [];
    if (months.isEmpty) return;
    final i = await showTkFilterSheet(
      context,
      title: 'Monthly tax summary (${excel ? 'Excel' : 'PDF'})',
      options: [for (final m in months) m.label],
    );
    if (i != null) await _open((repo) => repo.taxLink(months[i].value, excel: excel));
  }

  /// Receipts are per paid order, so this leads to the orders that have one.
  void _receipts() {
    _cubit.show(WalletList.orders, range: WalletRange.all);
    _say('Tap Receipt on the order you need.');
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Wallet',
      route: AppRoutes.wallet,
      isRoot: true,
      body: BlocConsumer<WalletCubit, WalletState>(
        // Another list or "Clear" drops the search, so the box is emptied too.
        listenWhen: (a, b) => a.filter != b.filter && b.filter.search.isEmpty,
        listener: (_, __) => _search.clear(),
        builder: (context, s) {
          final sum = s.data?.summary;
          String money(double? v) => v == null ? '-' : rupees(v);
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _cubit.refresh,
            child: TkStickyCountsList(
              name: 'wallet',
              controller: _scroll,
              padding: const EdgeInsets.only(bottom: 24),
              // The balance card scrolls away; the totals and the tabs stay.
              before: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _BalanceCard(
                    summary: sum,
                    onWithdraw: () => _withdraw(sum!),
                    onReceipt: _receipts,
                    onPdf: () => _tax(s, excel: false),
                    onExcel: () => _tax(s, excel: true),
                  ),
                ),
              ],
              counts: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  // Each total opens the rows it is made of.
                  child: StatusPillGrid(
                    columns: 2,
                    labels: const ['Pending', 'Withdrawn', 'Waiting', 'Lifetime earned'],
                    icons: const [Icons.hourglass_empty, Icons.account_balance_outlined, Icons.pending_actions_outlined, Icons.savings_outlined],
                    colors: const [Color(0xFFF59E0B), Color(0xFF0EA5E9), AppColors.attributes, Color(0xFF16A34A)],
                    counts: [money(sum?.pending), money(sum?.withdrawn), money(sum?.waiting), money(sum?.lifetime)],
                    onChanged: (i) => switch (i) {
                      0 => _cubit.show(WalletList.pending),
                      1 => _cubit.show(WalletList.withdrawals, range: WalletRange.all),
                      2 => _cubit.show(WalletList.withdrawals, range: WalletRange.all, status: 'pending'),
                      _ => _cubit.show(WalletList.orders, range: WalletRange.all),
                    },
                  ),
                ),
                const SizedBox(height: 10),
                TkTabPills(
                  labels: const ['Pending', 'Paid', 'Withdrawals'],
                  counts: [for (final t in _tabs) s.data?.counts[t] ?? 0],
                  icons: const [Icons.hourglass_empty, Icons.check_circle_outline, Icons.account_balance_outlined],
                  iconColors: const [Color(0xFFD97706), Color(0xFF16A34A), Color(0xFF2563EB)],
                  selected: _tabs.indexOf(s.list.tab),
                  onChanged: (i) => _cubit.show(const [WalletList.pending, WalletList.orders, WalletList.withdrawals][i]),
                ),
              ]),
              children: [
                if (s.list.tab == 'paid') _subTabs(s),
                _filterRow(s),
                if (s.list == WalletList.orders && s.data?.companyReady == false) const _CompanyNote(),
                ..._rows(s),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _subTabs(WalletState s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final (list, label) in const [(WalletList.orders, 'Orders'), (WalletList.other, 'Other')])
                  WalletChip(label: label, selected: s.list == list, onTap: () => _cubit.showSub(list)),
              ],
            ),
            Text(
              s.list == WalletList.orders ? 'Order money and return charges' : 'Money Taksh added or deducted, claims',
              style: const TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ],
        ),
      );

  /// Search and the filter button, with what is chosen written under them.
  Widget _filterRow(WalletState s) {
    final f = s.filter;
    final active = s.filtered || f.range != s.list.defaultRange;
    final chosen = [
      if (f.range == WalletRange.custom) walletDates(f) else f.range.label,
      if (f.type != null) walletDeliveryTypes[f.type]!,
      if (f.status != null) s.list.statuses[f.status]!,
    ].join(' \u00B7 ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        children: [
          if (s.list.hasOrders) ...[
            TkSearchBar(
              hint: 'Search order number',
              controller: _search,
              onChanged: _cubit.search,
              filterActive: active,
              onFilter: () => _openFilters(s),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              const Icon(Icons.event_outlined, size: 15, color: AppColors.slate500),
              const SizedBox(width: 5),
              Expanded(child: Text(chosen, style: const TextStyle(fontSize: 12.5, color: AppColors.slate700))),
              if (active) _link('Clear', _cubit.clearFilters),
              if (!s.list.hasOrders) _link('Filter', () => _openFilters(s)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _link(String text, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 10)),
        child: Text(text),
      );

  List<Widget> _rows(WalletState s) {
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
    if (s.items.isEmpty) return [_empty(s)];
    final total = s.items.fold<double>(0, (sum, e) => sum + e.amount);
    return [
      for (final e in s.items)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _EntryCard(
            entry: e,
            onReceipt: e.receiptOrderId == null || _opening
                ? null
                : () => _open((repo) => repo.receiptLink(e.receiptOrderId!)),
          ),
        ),
      if (s.loadingMore)
        spinner
      else ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Text(
            '${s.items.length} of ${s.data!.total} \u00B7 Total of these ${rupees(total)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
          ),
        ),
        // A short list cannot scroll, so the next page also has a button.
        if (s.hasMore) Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
      ],
    ];
  }

  Widget _empty(WalletState s) {
    final when = s.filter.range == WalletRange.today ? 'today' : 'in these dates';
    final message = s.filtered
        ? 'Nothing matches these filters.\nRemove a filter or widen the dates.'
        : switch (s.list) {
            WalletList.pending =>
              'Nothing waiting to be paid.\nMoney for an order shows here once you hand it over, with the day it will be paid.',
            WalletList.orders => 'No payments $when.\nChange the date to see older ones.',
            WalletList.other => 'No other money $when.\nMoney Taksh adds or deducts by hand shows here.',
            WalletList.withdrawals =>
              'No withdrawals $when.\nChange the date to see older requests, or ask to withdraw.',
          };
    return Column(
      children: [
        const SizedBox(height: 12),
        TkEmptyState(message: message, icon: Icons.account_balance_wallet_outlined),
        if (s.filtered)
          OutlinedButton(onPressed: _cubit.clearFilters, child: const Text('Clear filters'))
        else if (s.filter.range != WalletRange.all)
          OutlinedButton(
            onPressed: () => _cubit.apply(const WalletFilter(range: WalletRange.all)),
            child: const Text('Show all dates'),
          ),
      ],
    );
  }
}

/// The papers lack Taksh's own details for now.
class _CompanyNote extends StatelessWidget {
  const _CompanyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Text(
        "Taksh's company name and GSTIN are not set yet, so receipts and the tax summary download without them.",
        style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
      ),
    );
  }
}

/// Balance card: what is free to withdraw, Withdraw, and the papers.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.summary, required this.onWithdraw, required this.onReceipt, required this.onPdf, required this.onExcel});

  /// Null until the first answer is here.
  final WalletSummary? summary;
  final VoidCallback onWithdraw;
  final VoidCallback onReceipt;
  final VoidCallback onPdf;
  final VoidCallback onExcel;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final waiting = s == null || s.waiting <= 0
        ? null
        : '${rupees(s.waiting)} kept aside for ${s.waitingRequests} waiting request${s.waitingRequests == 1 ? '' : 's'}';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF39A7E4), Color(0xFF075A9B)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -40, child: _circle(130)),
          Positioned(right: 50, top: 40, child: _circle(60)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_balance_wallet_rounded, size: 17, color: Colors.white),
                    SizedBox(width: 6),
                    Text('Wallet balance', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(s == null ? '-' : rupees(s.balance),
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: s == null ? null : onWithdraw,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        disabledBackgroundColor: Colors.white70,
                        foregroundColor: const Color(0xFFB45F00),
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.north_east, size: 17),
                      label: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                Text(
                    waiting == null ? 'Free to withdraw' : 'Free to withdraw \u00B7 $waiting',
                    style: const TextStyle(fontSize: 12, color: Colors.white)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _download(Icons.receipt_long_outlined, 'Receipt', onReceipt)),
                    const SizedBox(width: 8),
                    Expanded(child: _download(Icons.picture_as_pdf_outlined, 'Tax PDF', onPdf)),
                    const SizedBox(width: 8),
                    Expanded(child: _download(Icons.table_chart_outlined, 'Excel', onExcel)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.12)),
      );

  Widget _download(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: Colors.white.withValues(alpha: 0.20),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 16, color: Colors.white),
                const SizedBox(width: 5),
                Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row: coloured arrow, what it is, and the amount with its status under it.
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, this.onReceipt});
  final WalletEntry entry;
  final VoidCallback? onReceipt;

  static Color _color(WalletTone tone) => switch (tone) {
        WalletTone.green => AppColors.success,
        WalletTone.red => AppColors.danger,
        WalletTone.amber => AppColors.warning,
        WalletTone.slate => AppColors.slate500,
      };

  @override
  Widget build(BuildContext context) {
    final color = _color(entry.tone);
    final moneyIn = entry.amount >= 0;
    final order = [
      if (entry.orderNumber != null) '#${entry.orderNumber}',
      if (entry.deliveryType != null) entry.deliveryType!,
    ].join(' \u00B7 ');
    const small = TextStyle(fontSize: 11.5, color: AppColors.textMuted);
    return TkCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(moneyIn ? Icons.south_west : Icons.north_east, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(entry.title,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.text)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${moneyIn ? '+' : ''}${rupees(entry.amount)}',
                      style: TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w800, color: moneyIn ? AppColors.successDeep : AppColors.slate900),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                if (entry.detail != null) Text(entry.detail!, style: small),
                if (order.isNotEmpty) Text(order, style: small),
                Text(entry.when, style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TkBadge(entry.badge, color: color),
                    if (entry.receiptOrderId != null)
                      TextButton.icon(
                        onPressed: onReceipt,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        icon: const Icon(Icons.receipt_long_outlined, size: 16),
                        label: const Text('Receipt', style: TextStyle(fontSize: 12.5)),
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
