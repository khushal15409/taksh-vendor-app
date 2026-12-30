import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../domain/entities/wallet_entry.dart';

/// Asks admin to pay out money from the wallet. Nothing leaves the wallet until admin approves.
class WithdrawSheet extends StatefulWidget {
  const WithdrawSheet({super.key, required this.summary, required this.onSend});
  final WalletSummary summary;

  /// Returns why it was not sent, or null when it was; the sheet then closes.
  final Future<String?> Function(String amount, String note) onSend;

  @override
  State<WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<WithdrawSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _sending = false;
  String? _error;

  double get _available => widget.summary.balance > 0 ? widget.summary.balance : 0;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Rounded down to the paisa, so a part is never more than what is there.
  void _fill(int percent) {
    final v = percent == 100 ? _available : (_available * percent).floor() / 100;
    setState(() => _amount.text = v.toStringAsFixed(2));
  }

  Future<void> _send() async {
    final amount = double.tryParse(_amount.text.trim());
    final problem = amount == null
        ? 'Enter the amount you want to withdraw.'
        : amount < 1
            ? 'The amount must be at least \u20B91.'
            : amount > _available
                ? 'You can ask for up to ${rupees(_available)}.'
                : null;
    if (problem != null) return setState(() => _error = problem);

    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await widget.onSend(_amount.text.trim(), _note.text);
    if (!mounted) return;
    if (error == null) return Navigator.of(context).pop();
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final empty = _available <= 0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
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
                    Text('Free to withdraw: ${rupees(_available)}', style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
                  ],
                ),
              ),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 16),
          if (empty)
            Text(
              widget.summary.waiting > 0
                  ? 'All your money is kept aside for waiting requests. You can ask again once admin checks them.'
                  : 'There is no money free to withdraw right now.',
              style: const TextStyle(fontSize: 13.5, color: AppColors.slate700),
            )
          else ...[
            TkTextField(
              label: 'Amount',
              hint: '0.00',
              controller: _amount,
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
                    onPressed: () => _fill(p),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TkTextField(
              label: 'Note for admin (optional)',
              hint: 'e.g. Please send to my registered bank account',
              controller: _note,
              maxLines: 2,
              maxLength: 500,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.danger)),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: empty || _sending ? null : _send,
              child: Text(_sending ? 'Sending...' : 'Send request'),
            ),
          ),
          const SizedBox(height: 10),
          const Center(
            child: Text('You ask \u2192 admin checks \u2192 money paid to your bank', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          ),
        ],
      ),
    );
  }
}
