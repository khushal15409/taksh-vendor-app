import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'auth_field.dart';
import 'upload_tile.dart';

/// Step 2: shop details, owner details and optional documents.
class RegisterDetailsStep extends StatefulWidget {
  const RegisterDetailsStep({super.key, required this.onNext, required this.onBack});

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  State<RegisterDetailsStep> createState() => _RegisterDetailsStepState();
}

class _RegisterDetailsStepState extends State<RegisterDetailsStep> {
  final _formKey = GlobalKey<FormState>();
  bool _pickupSame = true;

  String? _pin(String? v) => (v ?? '').trim().length == 6 ? null : 'Pincode must be 6 digits';

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title('Shop details'),
          const AuthField(label: 'Shop Name', required: true),
          const AuthField(label: 'Shop Address', required: true, maxLines: 2),
          AuthField(
              label: 'Shop Pincode',
              required: true,
              keyboardType: TextInputType.number,
              digitsOnly: true,
              maxLength: 6,
              validator: _pin),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: AuthField(label: 'Latitude', keyboardType: TextInputType.numberWithOptions(decimal: true))),
              SizedBox(width: 12),
              Expanded(child: AuthField(label: 'Longitude', keyboardType: TextInputType.numberWithOptions(decimal: true))),
            ],
          ),
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _pickupSame,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _pickupSame = v ?? true),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Pickup address is same as shop address',
                    style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.slate700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!_pickupSame) ...const [
            AuthField(label: 'Pickup Address', maxLines: 2),
            AuthField(label: 'Pickup Pincode', keyboardType: TextInputType.number, digitsOnly: true, maxLength: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: AuthField(label: 'Pickup Latitude', keyboardType: TextInputType.numberWithOptions(decimal: true))),
                SizedBox(width: 12),
                Expanded(child: AuthField(label: 'Pickup Longitude', keyboardType: TextInputType.numberWithOptions(decimal: true))),
              ],
            ),
          ],
          const UploadTile(label: 'Shop Images', hint: 'Multiple images allowed (max 15MB each)', multiple: true),
          const Divider(height: 28),
          _title('Owner details'),
          const AuthField(label: 'Owner Name', required: true),
          const UploadTile(label: 'Owner Image', hint: 'JPG, PNG (max 15MB) - Optional'),
          const AuthField(label: 'Owner Address', required: true, maxLines: 2),
          AuthField(
              label: 'Owner Pincode',
              required: true,
              keyboardType: TextInputType.number,
              digitsOnly: true,
              maxLength: 6,
              validator: _pin),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: AuthField(label: 'Latitude', keyboardType: TextInputType.numberWithOptions(decimal: true))),
              SizedBox(width: 12),
              Expanded(child: AuthField(label: 'Longitude', keyboardType: TextInputType.numberWithOptions(decimal: true))),
            ],
          ),
          AuthField(
            label: 'Mobile Number',
            required: true,
            keyboardType: TextInputType.phone,
            digitsOnly: true,
            maxLength: 10,
            validator: (v) => (v ?? '').trim().length == 10 ? null : 'Mobile number must be 10 digits',
          ),
          AuthField(
            label: 'Email',
            required: true,
            keyboardType: TextInputType.emailAddress,
            validator: (v) => (v ?? '').contains('@') ? null : 'Enter a valid email address',
          ),
          const Divider(height: 28),
          _title('Documents'),
          const UploadTile(label: 'GST File'),
          const AuthField(label: 'GST Number', helper: 'Optional', uppercase: true, maxLength: 15),
          const UploadTile(label: 'Non-GST declaration / EID certificate'),
          const AuthField(label: 'Non-GST EID number', hint: 'Filled in by the step 1 check', readOnly: true),
          const UploadTile(label: 'FSSAI File'),
          const AuthField(
              label: 'FSSAI number',
              hint: '14-digit licence number',
              helper: 'Optional',
              keyboardType: TextInputType.number,
              digitsOnly: true,
              maxLength: 14),
          const UploadTile(label: 'MSME File'),
          const UploadTile(label: 'Shop Agreement File'),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: widget.onBack, child: const Text('Back'))),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) widget.onNext();
                  },
                  child: const Text('Continue to KYC'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900)),
      );
}
