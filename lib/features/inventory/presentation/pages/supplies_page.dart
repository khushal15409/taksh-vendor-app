import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../data/mock/inventory_mock.dart';
import '../../domain/entities/supply.dart';
import '../widgets/new_supply_request_sheet.dart';

const List<String> _stages = ['pending', 'approved', 'rejected'];
const Map<String, String> _stageLabels = {
  'pending': 'Pending',
  'approved': 'Approved',
  'rejected': 'Rejected',
};
const Map<String, String> _statusLabels = {
  'Pending': 'Waiting on admin',
  'AwaitingReceipt': 'On its way to you',
  'Received': 'Received',
  'Rejected': 'Rejected by admin',
  'CenterRejected': 'Rejected by center',
};

class SuppliesPage extends StatefulWidget {
  const SuppliesPage({super.key});

  @override
  State<SuppliesPage> createState() => _SuppliesPageState();
}

class _SuppliesPageState extends State<SuppliesPage> {
  bool stockTab = false;
  String stage = 'pending';
  late final List<SupplyRequest> requests = List<SupplyRequest>.of(mockSupplyRequests);
  DateTime? from;
  DateTime? to;

  int _count(String s) => requests.where((r) => r.stage == s).length;

  Future<void> _openForm() async {
    final result = await showModalBottomSheet<NewSupplyRequestResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const NewSupplyRequestSheet(),
    );
    if (result == null || !mounted) return;
    setState(() {
      requests.insert(
        0,
        SupplyRequest(
          number: 'SUP-${(232 + requests.length).toString().padLeft(6, '0')}',
          date: 'Today',
          lines: result.lines,
          totalAmount: result.total,
          status: 'Pending',
        ),
      );
      stage = 'pending';
      stockTab = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Supply request sent to admin.')));
  }

  Future<void> _pickDate(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        from = picked;
      } else {
        to = picked;
      }
    });
  }

  String _fmt(DateTime? d) =>
      d == null ? 'Select date' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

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
    setState(() {
      r.status = 'Received';
      r.receivedOn = 'Today';
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = requests.where((r) => r.stage == stage).toList();
    return TkScaffold(
      title: 'Supplies',
      route: AppRoutes.supplies,
      isRoot: true,
      showCatalogueSwitches: true,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Ask Taksh for the things you pack and ship with - bags, seals, slips. Admin sends your request to a '
              'center that has them, and once they reach you, mark them received so your own stock is right.',
              style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.slate500),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _mainTab('My requests', !stockTab, () => setState(() => stockTab = false)),
                const SizedBox(width: 8),
                _mainTab('What I hold', stockTab, () => setState(() => stockTab = true)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!stockTab) ..._requestsView(list) else _stockView(),
        ],
      ),
    );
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

  List<Widget> _requestsView(List<SupplyRequest> list) {
    return [
      TkTabPills(
        labels: [for (final s in _stages) _stageLabels[s] ?? s],
        selected: _stages.indexOf(stage),
        onChanged: (i) => setState(() => stage = _stages[i]),
        counts: [for (final s in _stages) _count(s)],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: TkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ask for supplies',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              const SizedBox(height: 2),
              const Text('Add a line for each thing you need.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate500)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: TkButton('New request', icon: Icons.add, onPressed: _openForm),
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(_stageLabels[stage] ?? stage,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            ),
            Text('${list.length} ${list.length == 1 ? 'request' : 'requests'}',
                style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(child: _dateButton('From', from, () => _pickDate(true))),
            const SizedBox(width: 8),
            Expanded(child: _dateButton('To', to, () => _pickDate(false))),
            if (from != null || to != null)
              TextButton(
                onPressed: () => setState(() {
                  from = null;
                  to = null;
                }),
                child: const Text('Clear'),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: TkEmptyState(
            message: stage == 'pending'
                ? 'Nothing is waiting on admin right now.'
                : stage == 'approved'
                    ? 'Nothing has been approved yet.'
                    : 'Nothing of yours has been turned down.',
          ),
        )
      else
        for (final r in list)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: _RequestCard(
              request: r,
              onReceived: () => _markReceived(r),
              onMessage: (m) => setState(() => r.messages.add('You: $m')),
            ),
          ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Text(
          'A request goes to admin first. They send it to a center that has the items, and that center hands them '
          'over. Nothing is added to your stock until you mark it received here.',
          style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.slate500),
        ),
      ),
    ];
  }

  Widget _dateButton(String label, DateTime? value, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: onTap,
      child: Text('$label: ${_fmt(value)}', style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
    );
  }

  Widget _stockView() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('What I hold',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          const SizedBox(height: 2),
          const Text("One line per item per day. Yesterday's closing becomes today's opening.",
              style: TextStyle(fontSize: 12, color: AppColors.slate500)),
          const SizedBox(height: 12),
          if (mockStockRows.isEmpty)
            const TkEmptyState(message: 'Nothing yet. Stock appears once you mark a request received.')
          else
            for (final row in mockStockRows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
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
              ),
        ],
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
  final ValueChanged<String> onMessage;

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  final TextEditingController _msg = TextEditingController();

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
          Row(
            children: [
              Expanded(
                child: Text(r.number,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              ),
              TkBadge(_statusLabels[r.status] ?? r.status, color: _tone(r.status)),
            ],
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
                child: Text(m, style: const TextStyle(fontSize: 12, color: AppColors.slate700)),
              ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msg,
                  decoration: const InputDecoration(
                    hintText: 'Add a message',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  final text = _msg.text.trim();
                  if (text.isEmpty) return;
                  widget.onMessage(text);
                  _msg.clear();
                },
                child: const Text('Send'),
              ),
            ],
          ),
          if (r.status == 'AwaitingReceipt') ...[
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
