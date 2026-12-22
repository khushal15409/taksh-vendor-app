import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';

const String _termsKey = 'terms_accepted';
bool _termsShownThisSession = false;

/// Shows the vendor Terms & Conditions dialog on the first launch only. Once the vendor taps
/// "Agree and continue" it is remembered on this phone and never shown again (a reinstall clears it).
Future<void> showVendorTermsOnce(BuildContext context) async {
  if (_termsShownThisSession) return;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_termsKey) ?? false) return;
  if (!context.mounted) return;
  _termsShownThisSession = true;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _TermsDialog(),
  );
  await prefs.setBool(_termsKey, true);
}

class _TermsDialog extends StatefulWidget {
  const _TermsDialog();

  @override
  State<_TermsDialog> createState() => _TermsDialogState();
}

class _TermsDialogState extends State<_TermsDialog> {
  bool _agree = false;

  static const List<List<String>> _sections = <List<String>>[
    ['1. Eligibility', 'You confirm that the shop, GST / EID, PAN and bank details you gave Taksh are true and that you are allowed to sell the products you list.'],
    ['2. Products and pricing', 'Every product must be described honestly, with correct MRP, selling price, HSN and stock. Counterfeit, banned or expired goods are not allowed.'],
    ['3. Orders and shipping', 'Accept or reject a new order promptly. Accepted orders must be packed with proof photos and marked ready to ship within the promised time.'],
    ['4. Returns and cancellations', 'Returns, replacements and refunds follow the Taksh return policy. Cancellations by the vendor can affect your service rating.'],
    ['5. Charges and payouts', 'Taksh charges a commission and applicable taxes on every delivered order. The balance is paid into your verified bank account as per the payout cycle.'],
    ['6. Suspension', 'Taksh may suspend a shop that breaks these terms, receives repeated complaints or fails KYC verification.'],
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8, maxWidth: 640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFEEF1F6)))),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: const Color(0xFFFFF4EA), borderRadius: BorderRadius.circular(11)),
                      child: const Icon(Icons.description_outlined, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Terms & Conditions',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                          SizedBox(height: 4),
                          Text('Please read these before you carry on. They apply to everything you sell on Taksh.',
                              style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.slate500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final s in _sections) ...[
                        Text(s[0],
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                        const SizedBox(height: 4),
                        Text(s[1], style: const TextStyle(fontSize: 14, height: 1.6, color: AppColors.slate700)),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFEEF1F6)))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => setState(() => _agree = !_agree),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _agree,
                            activeColor: AppColors.primary,
                            onChanged: (v) => setState(() => _agree = v ?? false),
                          ),
                          const Expanded(
                            child: Text('I have read and agree to these terms.',
                                style: TextStyle(fontSize: 13, color: AppColors.slate700)),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _agree ? () => Navigator.of(context).pop() : null,
                        child: const Text('Agree and continue'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
