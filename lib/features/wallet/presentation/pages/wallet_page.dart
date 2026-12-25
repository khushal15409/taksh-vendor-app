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
  String query = '';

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
    final q = query.trim().toLowerCase();
    final entries = mockWalletEntries
        .where((e) => e.tab == tab && (e.title.toLowerCase().contains(q) || e.subtitle.toLowerCase().contains(q)))
        .toList();
    return TkScaffold(
      title: 'Wallet',
      route: AppRoutes.wallet,
      isRoot: true,
      body: TkStickyCountsList(
        name: 'wallet',
        padding: const EdgeInsets.only(bottom: 24),
        // The balance card scrolls away; the totals and the tabs stay.
        before: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _BalanceCard(
              onWithdraw: _openWithdraw,
              onReceipt: () => _snack('Receipt downloaded (demo)'),
              onPdf: () => _snack('Tax summary PDF (demo)'),
              onExcel: () => _snack('Tax summary Excel (demo)'),
            ),
          ),
        ],
        counts: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: StatusPillGrid(
              columns: 2,
              labels: const ['Pending', 'Withdrawn', 'Waiting', 'Lifetime earned'],
              icons: const [Icons.hourglass_empty, Icons.account_balance_outlined, Icons.pending_actions_outlined, Icons.savings_outlined],
              colors: const [Color(0xFFF59E0B), Color(0xFF0EA5E9), AppColors.attributes, Color(0xFF16A34A)],
              counts: [_money(s.pending), _money(s.withdrawn), _money(s.waiting), _money(s.lifetime)],
            ),
          ),
          const SizedBox(height: 10),
          TkTabPills(
            labels: const ['Pending', 'Paid', 'Withdrawals'],
            counts: [for (var t = 0; t < 3; t++) mockWalletEntries.where((e) => e.tab == t).length],
            icons: const [Icons.hourglass_empty, Icons.check_circle_outline, Icons.account_balance_outlined],
            iconColors: const [Color(0xFFD97706), Color(0xFF16A34A), Color(0xFF2563EB)],
            selected: tab,
            onChanged: (i) => setState(() {
              tab = i;
              range = 4;
            }),
          ),
        ]),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TkSearchBar(
              hint: 'Search entries',
              onChanged: (v) => setState(() => query = v),
              filterActive: range != 4,
              onFilter: () async {
                final i = await showTkFilterSheet(context, title: 'Period', options: walletRanges, selected: range);
                if (i != null && mounted) setState(() => range = i);
              },
            ),
          ),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: TkEmptyState(message: 'Nothing here for this period', icon: Icons.account_balance_wallet_outlined),
            )
          else
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _EntryCard(entry: e),
              ),
        ],
      ),
    );
  }
}

/// Orange balance card: amount, Withdraw, and the three downloads.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.onWithdraw, required this.onReceipt, required this.onPdf, required this.onExcel});
  final VoidCallback onWithdraw;
  final VoidCallback onReceipt;
  final VoidCallback onPdf;
  final VoidCallback onExcel;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFAE2B), Color(0xFFE97C00)],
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
                        child: Text(_money(mockWalletSummary.balance),
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: onWithdraw,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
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
                Text('${_money(mockWalletSummary.waiting)} on hold for 1 waiting request',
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

/// One entry: coloured arrow, what it is, and the amount with its status.
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});
  final WalletEntry entry;

  @override
  Widget build(BuildContext context) {
    final credit = entry.tab != 2;
    final color = _statusColor(entry.status);
    return TkCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(credit ? Icons.south_west : Icons.north_east, size: 19, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 2),
                Text(entry.subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                const SizedBox(height: 3),
                Text(entry.date, style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${credit ? '+' : '-'}${_money(entry.amount)}',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: credit ? AppColors.successDeep : AppColors.slate900),
              ),
              const SizedBox(height: 6),
              TkBadge(entry.status, color: color),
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
