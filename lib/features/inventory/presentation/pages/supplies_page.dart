import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../domain/entities/supply.dart';
import '../bloc/supplies_cubit.dart';
import '../widgets/new_supply_request_sheet.dart';

/// Bags, seals, slips asked from Taksh: the same page as the vendor web panel's Supplies, live from the API.
class SuppliesPage extends StatelessWidget {
  const SuppliesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SuppliesCubit>()..refresh(),
      child: const _SuppliesView(),
    );
  }
}

class _SuppliesView extends StatefulWidget {
  const _SuppliesView();

  @override
  State<_SuppliesView> createState() => _SuppliesViewState();
}

class _SuppliesViewState extends State<_SuppliesView> {
  final _scroll = ScrollController();

  SuppliesCubit get _cubit => context.read<SuppliesCubit>();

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

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openDateFilter(SuppliesState s) async {
    final i = await showTkFilterSheet(context,
        title: 'Filter by date', options: ['From: ${_fmt(s.from)}', 'To: ${_fmt(s.to)}', 'Clear dates']);
    if (i == null || !mounted) return;
    if (i == 2) return _cubit.setDates();

    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (i == 0 ? s.from : s.to) ?? now,
      firstDate: DateTime(2024),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked == null || !mounted) return;
    _cubit.setDates(from: i == 0 ? picked : s.from, to: i == 1 ? picked : s.to);
  }

  String _fmt(DateTime? d) =>
      d == null ? 'Select date' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _openForm() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => NewSupplyRequestSheet(
        onSend: (lines, slipPath) async {
          final (ok, message) = await _cubit.send(lines, slipPath: slipPath);
          if (!ok) return message;
          if (mounted) _say(message);
          return null;
        },
      ),
    );
  }

  Future<void> _markReceived(SupplyRequest r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark received'),
        content: const Text('Confirm everything on this request has reached you?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Confirm')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final (_, message) = await _cubit.markReceived(r.id);
    if (mounted) _say(message);
  }

  /// True when the message went through, so the box can be cleared.
  Future<bool> _sendMessage(SupplyRequest r, String text) async {
    final (ok, message) = await _cubit.addMessage(r.id, text);
    if (mounted) _say(message);
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Supplies',
      route: AppRoutes.supplies,
      isRoot: true,
      body: BlocBuilder<SuppliesCubit, SuppliesState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: TkStickyCountsList(
            name: 'supplies',
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 24),
            counts: Column(children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _mainTab('My requests', !s.stockTab, () => _cubit.showStock(false)),
                    _mainTab('What I hold', s.stockTab, () => _cubit.showStock(true)),
                  ],
                ),
              ),
              if (!s.stockTab) ...[const SizedBox(height: 8), _stageCounts(s)],
            ]),
            children: [
              ...s.stockTab ? _stockHead() : _requestsHead(s),
              ..._list(s),
            ],
          ),
        ),
      ),
    );
  }

  /// The rows of the open tab, or loading / error / nothing here.
  List<Widget> _list(SuppliesState s) {
    const spinner = Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
    if (s.loading && s.isEmpty) return const [spinner];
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
    return [
      if (s.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: TkEmptyState(
            message: s.stockTab
                ? 'Nothing yet. Stock appears once you mark a request received.'
                : s.query.isNotEmpty || s.from != null || s.to != null
                    ? 'No requests match this filter.'
                    : s.stage.emptyText,
          ),
        )
      else if (s.stockTab)
        for (final row in s.stock) _stockCard(row)
      else
        for (final r in s.requests)
          Padding(
            key: ValueKey(r.id), // the half-typed message stays with its request
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: _RequestCard(
              request: r,
              onReceived: () => _markReceived(r),
              onMessage: (text) => _sendMessage(r, text),
            ),
          ),
      if (s.loadingMore)
        spinner
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
      if (!s.stockTab)
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(
            'A request goes to admin first. They send it to a center that has the items, and that center '
            'hands them over. Nothing is added to your stock until you mark it received here.',
            style: TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
        ),
    ];
  }

  Widget _mainTab(String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: on ? AppColors.slate900 : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: on ? AppColors.slate900 : const Color(0xFFEDF2F7)),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.slate500)),
      ),
    );
  }

  Widget _stageCounts(SuppliesState s) {
    return TkTabPills(
      labels: [for (final stage in SupplyStage.values) stage.label],
      selected: s.stage.index,
      onChanged: (i) => _cubit.showStage(SupplyStage.values[i]),
      counts: [for (final stage in SupplyStage.values) s.counts[stage] ?? 0],
      icons: const [Icons.access_time, Icons.check_circle_outline, Icons.cancel_outlined],
      iconColors: const [Color(0xFFD97706), Color(0xFF16A34A), Color(0xFFDC2626)],
    );
  }

  List<Widget> _requestsHead(SuppliesState s) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TkButton('New request', icon: Icons.add, onPressed: _openForm),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: TkSearchBar(
          hint: 'Search by request number',
          onChanged: _cubit.search,
          filterActive: s.from != null || s.to != null,
          onFilter: () => _openDateFilter(s),
        ),
      ),
      const SizedBox(height: 8),
    ];
  }

  List<Widget> _stockHead() {
    return const [
      Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('What I hold', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            SizedBox(height: 2),
            Text("One line per item per day. Yesterday's closing becomes today's opening.",
                style: TextStyle(fontSize: 12, color: AppColors.slate500)),
          ],
        ),
      ),
    ];
  }

  Widget _stockCard(StockRow row) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: TkCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(row.item,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                ),
                Text(row.date, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _cell('Opening', '${row.opening}'),
                _cell('Came in', '${row.cameIn}'),
                _cell('Total', '${row.total}'),
                _cell('Used', '${row.used}'),
                _cell('Left', '${row.left}', bold: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(String label, String value, {bool bold = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: AppColors.slate500)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.slate900)),
        ],
      ),
    );
  }
}

class _RequestCard extends StatefulWidget {
  const _RequestCard({required this.request, required this.onReceived, required this.onMessage});
  final SupplyRequest request;
  final VoidCallback onReceived;
  final Future<bool> Function(String text) onMessage;

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  final TextEditingController _msg = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    final text = _msg.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final sent = await widget.onMessage(text);
    if (!mounted) return;
    if (sent) _msg.clear();
    setState(() => _sending = false);
  }

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Color _tone(String status) {
    switch (status) {
      case 'Received':
        return const Color(0xFF15803D);
      case 'Rejected':
      case 'CenterRejected':
        return const Color(0xFFB91C1C);
      case 'AwaitingReceipt':
        return const Color(0xFF1D4ED8);
      default:
        return const Color(0xFFB45309);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(r.number,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                TkBadge(r.statusLabel, color: _tone(r.status)),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            r.receivedOn == null ? r.date : '${r.date}  |  received on ${r.receivedOn}',
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
          const SizedBox(height: 10),
          for (final l in r.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${l.item} \u00D7 ${l.qty}',
                        style: const TextStyle(fontSize: 13, color: AppColors.slate700)),
                  ),
                  if (l.sent > 0)
                    Text('${l.sent} sent', style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
                ],
              ),
            ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text('${r.totalItems} items', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
              ),
              Text(rupees(r.totalAmount),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            ],
          ),
          const SizedBox(height: 10),
          const Text('MESSAGES',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.slate500)),
          const SizedBox(height: 4),
          if (r.messages.isEmpty)
            const Text('None yet', style: TextStyle(fontSize: 12, color: AppColors.slate500))
          else
            for (final m in r.messages)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text('${m.sender}: ${m.text}', style: const TextStyle(fontSize: 12, color: AppColors.slate700)),
              ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msg,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    hintText: 'Add a message',
                    counterText: '',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _sending ? null : _send,
                child: const Text('Send'),
              ),
            ],
          ),
          if (r.canReceive) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TkButton('Mark received', icon: Icons.check, onPressed: widget.onReceived),
            ),
          ],
        ],
      ),
    );
  }
}
