import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/wallet_mock.dart';
import '../../domain/entities/wallet_entry.dart';

String _money(double v) {
  final fixed = v.toStringAsFixed(2);
  final parts = fixed.split('.');
  final digits = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buf.write(digits[i]);
    if (fromEnd > 1 && (fromEnd == 4 || (fromEnd > 4 && (fromEnd - 4) % 2 == 0))) {
      buf.write(',');
    }
  }
  return '\u20B9$buf.${parts[1]}';
}

Color _statusColor(String s) {
  switch (s) {
    case 'Paid':
    case 'Approved':
      return AppColors.success;
    case 'Rejected':
      return AppColors.danger;
    default:
      return AppColors.warning;
  }
}

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  int tab = 0;
  int range = 4;

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _openWithdraw() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _WithdrawSheet(
        available: mockWalletSummary.balance,
        onSend: () {
          Navigator.of(ctx).pop();
          _snack('Withdrawal request sent to admin');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const s = mockWalletSummary;
    final entries = mockWalletEntries.where((e) => e.tab == tab).toList();
    return TkScaffold(
      title: 'Wallet',
      route: AppRoutes.wallet,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _BalanceCard(onWithdraw: _openWithdraw),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _MiniStat('Pending', _money(s.pending), 'Earned, paid once the return window ends', const Color(0xFFF59E0B))),
                const SizedBox(width: 12),
                Expanded(child: _MiniStat('Withdrawn', _money(s.withdrawn), 'Paid to your bank', const Color(0xFF0EA5E9))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _MiniStat('Waiting', _money(s.waiting), 'Withdrawal requests under review', AppColors.attributes)),
                const SizedBox(width: 12),
                Expanded(child: _MiniStat('Lifetime earned', _money(s.lifetime), 'Everything that reached your wallet', const Color(0xFF16A34A))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TkTabPills(
            labels: const ['Pending', 'Paid', 'Withdrawals'],
            selected: tab,
            onChanged: (i) => setState(() {
              tab = i;
              range = i == 0 ? 4 : 0;
            }),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: walletRanges.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final on = i == range;
                return GestureDetector(
                  onTap: () => setState(() => range = i),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: on ? AppColors.slate900 : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: on ? AppColors.slate900 : AppColors.borderSoft),
                    ),
                    child: Text(
                      walletRanges[i],
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: on ? Colors.white : AppColors.slate700),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _snack('Receipt downloaded (demo)'),
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('Receipt'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _snack('Tax summary PDF (demo)'),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Tax PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _snack('Tax summary Excel (demo)'),
                    icon: const Icon(Icons.table_chart_outlined, size: 18),
                    label: const Text('Excel'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: TkEmptyState(message: 'Nothing here for this period', icon: Icons.account_balance_wallet_outlined),
            )
          else
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _EntryCard(entry: e),
              ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.onWithdraw});
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.slate900,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              const Text(
                'WALLET BALANCE',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.4, color: Colors.white70),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _money(mockWalletSummary.balance),
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            'Free to withdraw \u00B7 ${_money(mockWalletSummary.waiting)} kept aside for 1 waiting request',
            style: const TextStyle(fontSize: 13, color: Colors.white60),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: onWithdraw,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.slate900,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.north_east, size: 18),
              label: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.hint, this.dot);
  final String label;
  final String value;
  final String hint;
  final Color dot;

  @override
  Widget build(BuildContext context) {
    return TkCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.slate500)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.slate900)),
          ),
          const SizedBox(height: 4),
          Text(hint, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), height: 1.4)),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});
  final WalletEntry entry;

  @override
  Widget build(BuildContext context) {
    final credit = entry.tab != 2;
    return TkCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 2),
                Text(entry.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                const SizedBox(height: 6),
                Text(entry.date, style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${credit ? '+' : '-'}${_money(entry.amount)}',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: credit ? AppColors.success : AppColors.slate900),
              ),
              const SizedBox(height: 6),
              TkBadge(entry.status, color: _statusColor(entry.status)),
            ],
          ),
        ],
      ),
    );
  }
}

class _WithdrawSheet extends StatefulWidget {
  const _WithdrawSheet({required this.available, required this.onSend});
  final double available;
  final VoidCallback onSend;

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final amountCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  @override
  void dispose() {
    amountCtrl.dispose();
    noteCtrl.dispose();
    super.dispose();
  }

  void _fill(double pct) {
    final v = (widget.available * pct).floorToDouble();
    setState(() => amountCtrl.text = v.toStringAsFixed(2));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Withdraw money', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    const SizedBox(height: 2),
                    Text('Free to withdraw: ${_money(widget.available)}', style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
                  ],
                ),
              ),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 16),
          TkTextField(
            label: 'Amount',
            hint: '0.00',
            controller: amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            prefixIcon: Icons.currency_rupee,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final p in const [25, 50, 75, 100])
                ActionChip(
                  label: Text(p == 100 ? 'All' : '$p%'),
                  backgroundColor: const Color(0xFFFFF5E5),
                  labelStyle: const TextStyle(color: Color(0xFF8A5300), fontWeight: FontWeight.w600),
                  onPressed: () => _fill(p / 100),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TkTextField(
            label: 'Note for admin (optional)',
            hint: 'e.g. Please send to my registered bank account',
            controller: noteCtrl,
            maxLines: 2,
            maxLength: 500,
          ),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: TkButton('Send request', onPressed: widget.onSend)),
          const SizedBox(height: 10),
          const Center(
            child: Text('You ask \u2192 admin checks \u2192 money paid to your bank', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          ),
        ],
      ),
    );
  }
}
