import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../bloc/registration_cubit.dart';
import '../bloc/registration_state.dart';
import 'auth_field.dart';
import 'registration_form_model.dart';
import 'upload_tile.dart';
import 'verify_strip.dart';

/// Step 3: KYC - Aadhaar, PAN and bank account, with the PAN and bank checks (Cashfree, on the server).
class RegisterKycStep extends StatefulWidget {
  const RegisterKycStep({super.key, required this.model, required this.onSubmit, required this.onBack, this.salesman = false});

  /// A salesman is filling it in for the shop.
  final bool salesman;

  final RegistrationFormModel model;
  final VoidCallback onSubmit;
  final VoidCallback onBack;

  @override
  State<RegisterKycStep> createState() => _RegisterKycStepState();
}

class _RegisterKycStepState extends State<RegisterKycStep> {
  final _formKey = GlobalKey<FormState>();

  RegistrationFormModel get m => widget.model;

  /// Called by the page's Submit; validates this step's form.
  bool validate() => _formKey.currentState?.validate() ?? false;

  static const _photo = ['jpg', 'jpeg', 'png'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: m,
      builder: (context, _) {
        return BlocBuilder<RegistrationCubit, RegistrationState>(
          buildWhen: (p, c) => p.pan != c.pan || p.bank != c.bank || p.check != c.check || p.submitting != c.submitting,
          builder: (context, state) {
            final cubit = context.read<RegistrationCubit>();
            return Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('KYC', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                  const SizedBox(height: 4),
                  const Text('All of it is required. The PAN and the bank account are checked before this can be saved.',
                      style: TextStyle(fontSize: 13, color: AppColors.slate500)),
                  const SizedBox(height: 16),
                  _h('Aadhaar'),
                  AuthField(
                    label: 'Aadhaar number',
                    controller: m.c('aadhaar_number'),
                    hint: '12 digits',
                    required: true,
                    keyboardType: TextInputType.number,
                    digitsOnly: true,
                    maxLength: 12,
                    validator: (v) => RegExp(r'^[0-9]{12}$').hasMatch((v ?? '').trim()) ? null : 'An Aadhaar number is 12 digits.',
                  ),
                  UploadTile(
                    label: 'Front of the card',
                    value: m.files('aadhaar_file'),
                    onChanged: (d) => m.setFiles('aadhaar_file', d),
                    extensions: _photo,
                    maxMb: 5,
                    required: true,
                  ),
                  UploadTile(
                    label: 'Back of the card',
                    value: m.files('aadhaar_back_file'),
                    onChanged: (d) => m.setFiles('aadhaar_back_file', d),
                    extensions: _photo,
                    maxMb: 5,
                    required: true,
                  ),
                  const Divider(height: 24),
                  _h('PAN'),
                  AuthField(
                    label: 'PAN',
                    controller: m.c('pan_number'),
                    hint: 'ABCDE1234F',
                    required: true,
                    uppercase: true,
                    maxLength: 10,
                    readOnly: m.isLocked('pan_number'),
                    onChanged: (_) => cubit.resetPan(),
                    validator: (v) => RegExp(r'^[A-Za-z]{5}[0-9]{4}[A-Za-z]$').hasMatch((v ?? '').trim()) ? null : 'A PAN looks like ABCDE1234F.',
                  ),
                  UploadTile(
                    label: 'Photo of the card',
                    value: m.files('pan_file'),
                    onChanged: (d) => m.setFiles('pan_file', d),
                    extensions: _photo,
                    maxMb: 5,
                    required: true,
                  ),
                  VerifyStrip(
                    label: 'Verify PAN',
                    ui: state.pan,
                    onVerify: () {
                      final pan = m.text('pan_number').toUpperCase();
                      if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
                        _say('Enter the PAN first (like ABCDE1234F).');
                        return;
                      }
                      cubit.verifyPan(pan);
                    },
                  ),
                  const Divider(height: 24),
                  _h('Bank account'),
                  AuthField(
                    label: 'Account number',
                    controller: m.c('bank_account_number'),
                    required: true,
                    keyboardType: TextInputType.number,
                    digitsOnly: true,
                    maxLength: 30,
                    onChanged: (_) => cubit.resetBank(),
                  ),
                  AuthField(
                    label: 'IFSC',
                    controller: m.c('ifsc_code'),
                    hint: 'HDFC0001234',
                    required: true,
                    uppercase: true,
                    maxLength: 11,
                    onChanged: (_) => cubit.resetBank(),
                    validator: (v) => RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch((v ?? '').trim())
                        ? null
                        : 'An IFSC code is 11 characters, like HDFC0001234.',
                  ),
                  AuthField(
                    label: 'Name on the account',
                    controller: m.c('bank_holder_name'),
                    required: true,
                    maxLength: 191,
                    onChanged: (_) => cubit.resetBank(),
                  ),
                  AuthField(label: 'Bank', controller: m.c('bank_name'), required: true, maxLength: 191),
                  AuthField(label: 'Branch', controller: m.c('bank_branch'), required: true, maxLength: 191),
                  UploadTile(
                    label: 'Passbook or cancelled cheque',
                    value: m.files('bank_file'),
                    onChanged: (d) => m.setFiles('bank_file', d),
                    extensions: const ['jpg', 'jpeg', 'png', 'pdf'],
                    maxMb: 5,
                    required: true,
                  ),
                  VerifyStrip(
                    label: 'Verify bank account',
                    ui: state.bank,
                    onVerify: () {
                      final account = m.text('bank_account_number');
                      final ifsc = m.text('ifsc_code').toUpperCase();
                      if (account.isEmpty || !RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(ifsc)) {
                        _say('Enter the account number and IFSC first.');
                        return;
                      }
                      cubit.verifyBank(account: account, ifsc: ifsc, name: m.text('bank_holder_name'));
                    },
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: OutlinedButton(onPressed: state.submitting ? null : widget.onBack, child: const Text('Back'))),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: state.submitting
                              ? null
                              : () {
                                  if (validate()) widget.onSubmit();
                                },
                          child: Text(widget.salesman ? 'Save and approve' : 'Submit registration'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
      );
}
