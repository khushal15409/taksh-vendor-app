import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';

class BankDetailsPage extends StatefulWidget {
  const BankDetailsPage({super.key});

  @override
  State<BankDetailsPage> createState() => _BankDetailsPageState();
}

class _BankDetailsPageState extends State<BankDetailsPage> {
  /// Once saved, the bank details are locked (as on the web panel).
  bool locked = true;
  bool verified = true;
  bool accountVerified = false;
  bool ifscVerified = false;
  bool fileAttached = false;

  final account = TextEditingController();
  final ifsc = TextEditingController();
  final holder = TextEditingController();
  final bank = TextEditingController();
  final branch = TextEditingController();
  final upi = TextEditingController();

  static const _saved = <List<String>>[
    ['Account number', '50100123456789'],
    ['IFSC', 'HDFC0001234'],
    ['Name on the account', 'Rajesh Kumar Sharma'],
    ['Bank', 'HDFC Bank'],
    ['Branch', 'Koregaon Park, Pune'],
    ['UPI ID', 'rajesh.sharma@okhdfcbank'],
  ];

  @override
  void dispose() {
    account.dispose();
    ifsc.dispose();
    holder.dispose();
    bank.dispose();
    branch.dispose();
    upi.dispose();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Bank Details',
      route: AppRoutes.bank,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const TkSectionTitle('Settings'),
          TkCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Bank Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    ),
                    TkBadge(verified ? 'Verified' : 'Not verified', color: verified ? AppColors.success : AppColors.warning),
                  ],
                ),
                const SizedBox(height: 4),
                if (locked) ..._lockedView() else ..._formView(),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() {
              locked = !locked;
              verified = locked;
            }),
            child: Text(locked ? 'Preview: not-yet-saved form' : 'Preview: locked state'),
          ),
        ],
      ),
    );
  }

  List<Widget> _lockedView() {
    return [
      const Text('The account the earnings are paid into.', style: TextStyle(fontSize: 12, color: AppColors.slate500)),
      const SizedBox(height: 16),
      for (final row in _saved)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.slateBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEDF2F7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row[0].toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: Color(0xFF94A3B8))),
              const SizedBox(height: 4),
              Text(row[1], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.slate900)),
            ],
          ),
        ),
      OutlinedButton.icon(
        onPressed: () => _snack('Opening passbook or cheque (demo)'),
        icon: const Icon(Icons.description_outlined, size: 18),
        label: const Text('View passbook or cheque'),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7E6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.lock_outline, size: 16, color: Color(0xFF7C4A03)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bank details cannot be changed once they are on file. To change them, raise a support ticket.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF7C4A03), height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.ticketCreate),
                    child: const Text(
                      'Raise a support ticket',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7C4A03), decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _verifyRow(String label, String hint, TextEditingController c, bool done, VoidCallback onVerify, {TextInputType? type, int? maxLength}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: TkTextField(label: '$label *', hint: hint, controller: c, keyboardType: type, maxLength: maxLength)),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: done
                  ? const Center(child: TkBadge('Verified', color: AppColors.success))
                  : OutlinedButton(onPressed: onVerify, child: const Text('Verify')),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _formView() {
    return [
      const Text(
        'The account the earnings are paid into. These are the same details taken when the shop was registered, so changing them here changes them everywhere.',
        style: TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.4),
      ),
      const SizedBox(height: 16),
      const Text('Bank account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
      const SizedBox(height: 12),
      _verifyRow('Account number', 'Enter account number', account, accountVerified, () {
        setState(() => accountVerified = true);
        _snack('Account number verified (demo)');
      }, type: TextInputType.number),
      const SizedBox(height: 12),
      _verifyRow('IFSC', 'e.g. HDFC0001234', ifsc, ifscVerified, () {
        setState(() => ifscVerified = true);
        _snack('IFSC verified (demo)');
      }, maxLength: 11),
      const SizedBox(height: 12),
      TkTextField(label: 'Name on the account *', hint: 'As printed on the passbook', controller: holder),
      const SizedBox(height: 12),
      TkTextField(label: 'Bank *', hint: 'Bank name', controller: bank),
      const SizedBox(height: 12),
      TkTextField(label: 'Branch *', hint: 'Branch name', controller: branch),
      const SizedBox(height: 12),
      const Text('Passbook or cancelled cheque *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: () => setState(() => fileAttached = !fileAttached),
        icon: Icon(fileAttached ? Icons.check_circle_outline : Icons.upload_file, size: 18),
        label: Text(fileAttached ? 'passbook.jpg attached' : 'Upload file'),
      ),
      const SizedBox(height: 12),
      TkTextField(label: 'UPI ID (optional)', hint: 'name@bank', controller: upi),
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: TkButton('Save Bank Details', onPressed: () => _snack('Bank details saved (demo)')),
      ),
    ];
  }
}
