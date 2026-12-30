import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../../auth/presentation/bloc/registration_state.dart' show VerifyStatus;
import '../../../auth/presentation/widgets/auth_field.dart';
import '../../../auth/presentation/widgets/upload_tile.dart';
import '../../../auth/presentation/widgets/verify_strip.dart';
import '../../domain/entities/bank_details.dart';
import '../bloc/bank_cubit.dart';

/// The account the earnings are paid into: the same page as the vendor web panel's Bank Details, live
/// from the API. Once an account is on file it can only be read.
class BankDetailsPage extends StatelessWidget {
  const BankDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<BankCubit>()..load(), child: const _BankView());
  }
}

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Opens the passbook or cheque in the phone's browser / viewer.
Future<void> _openFile(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) _say(context, 'Could not open the file.');
}

class _BankView extends StatelessWidget {
  const _BankView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BankCubit>();
    return TkScaffold(
      title: 'Bank Details',
      route: AppRoutes.bank,
      isRoot: true,
      body: BlocBuilder<BankCubit, BankState>(
        builder: (context, s) {
          final d = s.details;
          if (d == null) return _waiting(s, cubit);
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              final error = await cubit.load();
              if (error != null && context.mounted) _say(context, error);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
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
                          TkBadge(d.verified ? 'Verified' : 'Not verified', color: d.verified ? AppColors.success : AppColors.warning),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (d.locked) _OnFile(details: d) else _BankForm(details: d),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _waiting(BankState s, BankCubit cubit) => Center(
        child: s.error == null
            ? const CircularProgressIndicator(color: AppColors.primary)
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.slate500)),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: cubit.load, child: const Text('Try again')),
                  ],
                ),
              ),
      );
}

/// The account on file, read-only.
class _OnFile extends StatelessWidget {
  const _OnFile({required this.details});
  final BankDetails details;

  @override
  Widget build(BuildContext context) {
    final d = details;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('The account the earnings are paid into.', style: TextStyle(fontSize: 12, color: AppColors.slate500)),
        const SizedBox(height: 16),
        for (final (label, value) in [
          ('Account number', d.account),
          ('IFSC', d.ifsc),
          ('Name on the account', d.holder),
          ('Bank', d.bank),
          ('Branch', d.branch),
          ('UPI ID', d.upi),
        ])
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
                Text(label.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5, color: Color(0xFF94A3B8))),
                const SizedBox(height: 4),
                Text(value.trim().isEmpty ? '\u2014' : value,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.slate900)),
              ],
            ),
          ),
        if (d.fileUrl != null) ...[
          OutlinedButton.icon(
            onPressed: () => _openFile(context, d.fileUrl!),
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('View passbook or cheque'),
          ),
          const SizedBox(height: 16),
        ],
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
      ],
    );
  }
}

/// The first save, while no account is on file. The account must pass the bank's check before it can be saved.
class _BankForm extends StatefulWidget {
  const _BankForm({required this.details});
  final BankDetails details;

  @override
  State<_BankForm> createState() => _BankFormState();
}

class _BankFormState extends State<_BankForm> {
  final _formKey = GlobalKey<FormState>();
  late final _account = TextEditingController(text: widget.details.account);
  late final _ifsc = TextEditingController(text: widget.details.ifsc);
  late final _holder = TextEditingController(text: widget.details.holder);
  late final _bank = TextEditingController(text: widget.details.bank);
  late final _branch = TextEditingController(text: widget.details.branch);
  late final _upi = TextEditingController(text: widget.details.upi);
  List<PickedDoc> _file = const [];

  BankCubit get _cubit => context.read<BankCubit>();

  @override
  void dispose() {
    for (final c in [_account, _ifsc, _holder, _bank, _branch, _upi]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _ifscError(String? v) => RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch((v ?? '').trim())
      ? null
      : 'An IFSC code is 11 characters, like HDFC0001234.';

  void _verify() {
    if (_account.text.trim().isEmpty || _ifscError(_ifsc.text) != null) {
      return _say(context, 'Enter the account number and IFSC first.');
    }
    _cubit.verify(account: _account.text.trim(), ifsc: _ifsc.text.trim(), name: _holder.text.trim());
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_cubit.state.check.verified) {
      return _say(context, 'The bank account has not been verified. Run the check before saving.');
    }
    final messenger = ScaffoldMessenger.of(context); // the form is gone once the account is on file
    final (_, message) = await _cubit.save({
      'bank_account_number': _account.text.trim(),
      'ifsc_code': _ifsc.text.trim(),
      'bank_holder_name': _holder.text.trim(),
      'bank_name': _bank.text.trim(),
      'bank_branch': _branch.text.trim(),
      if (_upi.text.trim().isNotEmpty) 'upi': _upi.text.trim(),
    }, _file.firstOrNull);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final onFile = widget.details.fileUrl;
    return BlocBuilder<BankCubit, BankState>(
      builder: (context, s) => Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The account the earnings are paid into. These are the same details taken when the shop was registered, so changing them here changes them everywhere.',
              style: TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.4),
            ),
            const SizedBox(height: 16),
            const Text('Bank account', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            const SizedBox(height: 4),
            const Text('The account is checked with the bank before it can be saved.',
                style: TextStyle(fontSize: 12, color: AppColors.slate500)),
            const SizedBox(height: 12),
            for (final e in s.fieldErrors.values.toSet())
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(e, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.danger)),
              ),
            AuthField(
              label: 'Account number',
              controller: _account,
              hint: 'Enter account number',
              required: true,
              keyboardType: TextInputType.number,
              digitsOnly: true,
              maxLength: 30,
              onChanged: (_) => _cubit.detailsChanged(),
            ),
            AuthField(
              label: 'IFSC',
              controller: _ifsc,
              hint: 'HDFC0001234',
              required: true,
              uppercase: true,
              maxLength: 11,
              onChanged: (_) => _cubit.detailsChanged(),
              validator: _ifscError,
            ),
            AuthField(
              label: 'Name on the account',
              controller: _holder,
              hint: 'As printed on the passbook',
              required: true,
              maxLength: 191,
              onChanged: (_) => _cubit.detailsChanged(),
            ),
            VerifyStrip(label: 'Verify account', ui: s.check, onVerify: s.saving ? null : _verify),
            AuthField(label: 'Bank', controller: _bank, hint: 'Bank name', required: true, maxLength: 191),
            AuthField(label: 'Branch', controller: _branch, hint: 'Branch name', required: true, maxLength: 191),
            UploadTile(
              label: 'Passbook or cancelled cheque',
              value: _file,
              onChanged: (d) => setState(() => _file = d),
              maxMb: 5,
              required: onFile == null,
            ),
            if (onFile != null)
              TextButton(onPressed: () => _openFile(context, onFile), child: const Text('View the one on file')),
            AuthField(label: 'UPI ID (optional)', controller: _upi, hint: 'name@bank', maxLength: 255),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: s.saving || s.check.status == VerifyStatus.busy ? null : _save,
                child: Text(s.saving ? 'Saving...' : 'Save Bank Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
