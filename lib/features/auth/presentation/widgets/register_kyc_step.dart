import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'auth_field.dart';
import 'upload_tile.dart';

/// Step 3: KYC - Aadhaar, PAN and bank account. All required.
class RegisterKycStep extends StatefulWidget {
  const RegisterKycStep({super.key, required this.onSubmit, required this.onBack});

  final VoidCallback onSubmit;
  final VoidCallback onBack;

  @override
  State<RegisterKycStep> createState() => _RegisterKycStepState();
}

class _RegisterKycStepState extends State<RegisterKycStep> {
  final _formKey = GlobalKey<FormState>();
  bool _override = false;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('KYC', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900)),
          const SizedBox(height: 4),
          const Text('All of it is required. The PAN and the bank account are checked before this can be saved.',
              style: TextStyle(fontSize: 13, color: AppColors.slate500)),
          const SizedBox(height: 16),
          _h('Aadhaar'),
          AuthField(
            label: 'Aadhaar number',
            hint: '12 digits',
            required: true,
            keyboardType: TextInputType.number,
            digitsOnly: true,
            maxLength: 12,
            validator: (v) => (v ?? '').trim().length == 12 ? null : 'Aadhaar number must be 12 digits',
          ),
          const UploadTile(label: 'Front of the card', required: true, hint: 'JPG, PNG, PDF (max 15MB)'),
          const UploadTile(label: 'Back of the card', required: true, hint: 'JPG, PNG, PDF (max 15MB)'),
          const Divider(height: 24),
          _h('PAN'),
          AuthField(
            label: 'PAN',
            hint: 'ABCDE1234F',
            required: true,
            uppercase: true,
            maxLength: 10,
            validator: (v) => (v ?? '').trim().length == 10 ? null : 'PAN must be 10 characters',
          ),
          const UploadTile(label: 'Photo of the card', required: true, hint: 'JPG, PNG, PDF (max 15MB)'),
          const Divider(height: 24),
          _h('Bank account'),
          const AuthField(
              label: 'Account number', required: true, keyboardType: TextInputType.number, digitsOnly: true, maxLength: 18),
          AuthField(
            label: 'IFSC',
            hint: 'HDFC0001234',
            required: true,
            uppercase: true,
            maxLength: 11,
            validator: (v) => (v ?? '').trim().length == 11 ? null : 'IFSC must be 11 characters',
          ),
          const AuthField(label: 'Name on the account', required: true),
          const AuthField(label: 'Bank', required: true),
          const AuthField(label: 'Branch', required: true),
          const UploadTile(label: 'Passbook or cancelled cheque', required: true, hint: 'JPG, PNG, PDF (max 15MB)'),
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _override,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _override = v ?? false),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('A check could not be completed - save anyway',
                    style: TextStyle(fontSize: 13, color: AppColors.slate700)),
              ),
            ],
          ),
          if (_override) ...const [
            SizedBox(height: 10),
            AuthField(label: 'Reason', hint: 'Why it could not be verified'),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: widget.onBack, child: const Text('Back'))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) widget.onSubmit();
                  },
                  child: const Text('Submit registration'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.slate900)),
      );
}
