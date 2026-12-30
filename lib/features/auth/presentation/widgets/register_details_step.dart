import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../bloc/registration_cubit.dart';
import 'auth_field.dart';
import 'registration_form_model.dart';
import 'upload_tile.dart';

/// Step 2: shop details, owner details and documents. Fields the step 1 check filled are locked
/// (read only), as on the web form.
class RegisterDetailsStep extends StatefulWidget {
  const RegisterDetailsStep({super.key, required this.model, required this.onNext, required this.onBack, this.salesman = false});

  /// A salesman is filling it in for the shop.
  final bool salesman;

  final RegistrationFormModel model;
  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  State<RegisterDetailsStep> createState() => _RegisterDetailsStepState();
}

class _RegisterDetailsStepState extends State<RegisterDetailsStep> {
  final _formKey = GlobalKey<FormState>();

  RegistrationFormModel get m => widget.model;

  String? _pin(String? v) => RegExp(r'^[0-9]{6}$').hasMatch((v ?? '').trim()) ? null : 'A pincode is 6 digits.';

  String? _pinOptional(String? v) => (v ?? '').trim().isEmpty ? null : _pin(v);

  String? Function(String?) _coordinate(double limit) => (v) {
        final t = (v ?? '').trim();
        if (t.isEmpty) return null;
        final n = double.tryParse(t);
        return (n == null || n.abs() > limit) ? 'Enter a valid value' : null;
      };

  /// A required text field that the step 1 check may have locked.
  Widget _field(String name, String label, {bool required = true, int maxLines = 1, int? maxLength, String? Function(String?)? validator,
      TextInputType? keyboard, bool digits = false, bool upper = false, String? hint, String? helper}) {
    return AuthField(
      label: label,
      controller: m.c(name),
      required: required,
      readOnly: m.isLocked(name),
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboard,
      digitsOnly: digits,
      uppercase: upper,
      hint: hint,
      helper: helper,
      validator: validator,
    );
  }

  Widget _latLng(String latName, String lngName, {String prefix = ''}) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AuthField(
              label: '${prefix}Latitude',
              controller: m.c(latName),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              validator: _coordinate(90),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AuthField(
              label: '${prefix}Longitude',
              controller: m.c(lngName),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              validator: _coordinate(180),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: m,
      builder: (context, _) {
        final isGst = context.select((RegistrationCubit c) => c.state.check?.isGst ?? true);
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _title('Shop details'),
              _field('shop_name', 'Shop Name', maxLength: 255),
              _field('shop_address', 'Shop Address', maxLines: 2),
              _field('shop_pincode', 'Shop Pincode', keyboard: TextInputType.number, digits: true, maxLength: 6, validator: _pin),
              _latLng('shop_latitude', 'shop_longitude'),
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: m.pickupSame,
                      activeColor: AppColors.primary,
                      onChanged: (v) => m.setPickupSame(v ?? true),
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
              if (!m.pickupSame) ...[
                _field('pickup_address', 'Pickup Address', required: false, maxLines: 2),
                _field('pickup_pincode', 'Pickup Pincode', required: false, keyboard: TextInputType.number, digits: true, maxLength: 6, validator: _pinOptional),
                _latLng('pickup_latitude', 'pickup_longitude', prefix: 'Pickup '),
              ],
              UploadTile(
                label: 'Shop Images',
                value: m.files('shop_images'),
                onChanged: (d) => m.setFiles('shop_images', d),
                extensions: const ['jpg', 'jpeg', 'png', 'gif'],
                multiple: true,
              ),
              const Divider(height: 28),
              _title('Owner details'),
              _field('owner_name', 'Owner Name', maxLength: 255),
              UploadTile(
                label: 'Owner Image',
                value: m.files('owner_image'),
                onChanged: (d) => m.setFiles('owner_image', d),
                extensions: const ['jpg', 'jpeg', 'png', 'gif'],
              ),
              _field('owner_address', 'Owner Address', maxLines: 2),
              _field('owner_pincode', 'Owner Pincode', keyboard: TextInputType.number, digits: true, maxLength: 6, validator: _pin),
              _latLng('owner_latitude', 'owner_longitude'),
              _field(
                'mobile_number',
                'Mobile Number',
                keyboard: TextInputType.phone,
                digits: true,
                maxLength: 10,
                helper: widget.salesman ? 'This is the number they log in with.' : 'This is also your login number',
                validator: (v) => RegExp(r'^[0-9]{10}$').hasMatch((v ?? '').trim()) ? null : 'The mobile number must be 10 digits.',
              ),
              _field(
                'email',
                'Email',
                keyboard: TextInputType.emailAddress,
                maxLength: 255,
                validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a working email address.',
              ),
              const Divider(height: 28),
              _title('Documents'),
              // One of the two, never both: it follows the step 1 check.
              if (isGst) ...[
                UploadTile(
                  label: 'GST File',
                  value: m.files('gst_file'),
                  onChanged: (d) => m.setFiles('gst_file', d),
                  required: true,
                ),
                _field('gst_number', 'GST Number', required: false, upper: true, maxLength: 15, helper: 'Filled in by the step 1 check'),
              ] else ...[
                UploadTile(
                  label: 'Non-GST declaration / EID certificate',
                  value: m.files('non_gst_file'),
                  onChanged: (d) => m.setFiles('non_gst_file', d),
                  required: true,
                ),
                AuthField(
                  label: 'Non-GST EID number',
                  controller: m.c('eid_number'),
                  hint: 'Filled in by the step 1 check',
                  readOnly: true,
                ),
              ],
              UploadTile(label: 'FSSAI File', value: m.files('fssai_file'), onChanged: (d) => m.setFiles('fssai_file', d)),
              _field(
                'fssai_number',
                'FSSAI number',
                required: false,
                hint: '14-digit licence number',
                helper: 'Optional',
                keyboard: TextInputType.number,
                digits: true,
                maxLength: 14,
                validator: (v) => (v ?? '').trim().isEmpty || (v ?? '').trim().length == 14 ? null : 'The FSSAI number must be 14 digits.',
              ),
              UploadTile(label: 'MSME File', value: m.files('msme_file'), onChanged: (d) => m.setFiles('msme_file', d)),
              UploadTile(
                label: 'Shop Agreement File',
                value: m.files('shop_agreement_file'),
                onChanged: (d) => m.setFiles('shop_agreement_file', d),
              ),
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
      },
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
      );
}
