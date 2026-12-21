import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/indian_states.dart';
import '../../domain/entities/registration.dart';
import '../bloc/registration_cubit.dart';
import '../bloc/registration_state.dart';
import 'auth_field.dart';
import 'registration_form_model.dart';

/// Step 1: GST / non-GST business check (GSTIN, or PAN + EID), checked on the server.
/// What it checks is filled into step 2 and locked there.
class RegisterBusinessStep extends StatefulWidget {
  const RegisterBusinessStep({super.key, required this.model, required this.onNext});

  final RegistrationFormModel model;
  final VoidCallback onNext;

  @override
  State<RegisterBusinessStep> createState() => _RegisterBusinessStepState();
}

class _RegisterBusinessStepState extends State<RegisterBusinessStep> {
  final _formKey = GlobalKey<FormState>();
  final _gstin = TextEditingController();
  final _pan = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pincode = TextEditingController();
  final _district = TextEditingController();
  final _city = TextEditingController();
  final _building = TextEditingController();
  final _street = TextEditingController();
  final _eid = TextEditingController();

  bool _hasGst = true;
  String? _state;

  @override
  void dispose() {
    for (final c in [_gstin, _pan, _name, _email, _pincode, _district, _city, _building, _street, _eid]) {
      c.dispose();
    }
    super.dispose();
  }

  void _verify() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cubit = context.read<RegistrationCubit>();
    if (_hasGst) {
      cubit.checkGst(_gstin.text.trim().toUpperCase());
    } else {
      cubit.checkNonGst({
        'pan': _pan.text.trim().toUpperCase(),
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'state': _state!,
        'pincode': _pincode.text.trim(),
        'district': _district.text.trim(),
        'city': _city.text.trim(),
        'building': _building.text.trim(),
        'street': _street.text.trim(),
        'eid': _eid.text.trim().toUpperCase(),
      });
    }
  }

  void _change() {
    widget.model.clearCheck();
    context.read<RegistrationCubit>().clearCheck();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegistrationCubit, RegistrationState>(
      buildWhen: (p, c) => p.check != c.check || p.checking != c.checking || p.states != c.states,
      builder: (context, state) {
        final check = state.check;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Do you have a GST number?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            const SizedBox(height: 4),
            const Text('Both work. What we check here is filled into step 2 and locked.',
                style: TextStyle(fontSize: 13, color: AppColors.slate500)),
            const SizedBox(height: 14),
            _choice('Yes, I have GST', 'Enter the GSTIN. GST number and business name come from the GST network.', 'GSTIN',
                _hasGst, check == null ? () => setState(() => _hasGst = true) : null),
            const SizedBox(height: 10),
            _choice('No, I do not have GST', 'Sell without GST using an Enrolment ID (EID).', 'PAN + EID', !_hasGst,
                check == null ? () => setState(() => _hasGst = false) : null),
            const SizedBox(height: 16),
            if (check != null)
              _verifiedCard(check)
            else
              Form(key: _formKey, child: _hasGst ? _gstForm(state) : _nonGstForm(state)),
          ],
        );
      },
    );
  }

  Widget _choice(String title, String sub, String tag, bool on, VoidCallback? onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: on ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? AppColors.primary : AppColors.borderSoft, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, color: on ? AppColors.primary : AppColors.slate500),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.slate900)),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.slateBg, borderRadius: BorderRadius.circular(20)),
              child: Text(tag, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.slate700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(RegistrationState state, String label) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: state.checking ? null : _verify,
          child: state.checking
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : Text(label),
        ),
      );

  Widget _gstForm(RegistrationState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthField(
          label: 'GSTIN',
          controller: _gstin,
          hint: '24ABCDE1234F1Z5',
          uppercase: true,
          maxLength: 15,
          validator: (v) => RegExp(r'^[0-9]{2}[A-Za-z0-9]{13}$').hasMatch((v ?? '').trim())
              ? null
              : 'A GSTIN is 15 characters, like 24ABCDE1234F1Z5.',
        ),
        _button(state, 'Verify GSTIN'),
      ],
    );
  }

  String? _required(String label, String? v) => (v ?? '').trim().isEmpty ? '$label is required' : null;

  Widget _nonGstForm(RegistrationState state) {
    final states = state.states.isNotEmpty ? state.states : kIndianStates;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Register on the GST portal to get an Enrolment ID (EID) if you do not have one.',
            style: TextStyle(fontSize: 12, color: AppColors.slate500)),
        const SizedBox(height: 12),
        _h('PAN and contact'),
        AuthField(
          label: 'PAN number',
          controller: _pan,
          hint: 'ABCDE1234F',
          uppercase: true,
          maxLength: 10,
          validator: (v) => RegExp(r'^[A-Za-z]{5}[0-9]{4}[A-Za-z]$').hasMatch((v ?? '').trim()) ? null : 'A PAN looks like ABCDE1234F.',
        ),
        AuthField(label: 'Name as per PAN', controller: _name, required: true, maxLength: 191),
        AuthField(
          label: 'Email',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a working email address.',
        ),
        _h('Address'),
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: DropdownButtonFormField<String>(
            value: _state,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'State'),
            hint: const Text('Choose a state'),
            items: [for (final s in states) DropdownMenuItem(value: s, child: Text(s))],
            validator: (v) => v == null ? 'Choose a state' : null,
            onChanged: (v) => setState(() => _state = v),
          ),
        ),
        AuthField(
          label: 'Pincode',
          controller: _pincode,
          keyboardType: TextInputType.number,
          digitsOnly: true,
          maxLength: 6,
          validator: (v) => (v ?? '').trim().length == 6 ? null : 'A pincode is 6 digits.',
        ),
        AuthField(label: 'District', controller: _district, maxLength: 100, validator: (v) => _required('District', v)),
        AuthField(label: 'City', controller: _city, maxLength: 100, validator: (v) => _required('City', v)),
        AuthField(label: 'Room / floor / building', controller: _building, maxLength: 191, validator: (v) => _required('Room / floor / building', v)),
        AuthField(label: 'Street / locality / landmark', controller: _street, maxLength: 191, validator: (v) => _required('Street / locality', v)),
        _h('Enrolment ID'),
        AuthField(
          label: 'EID number',
          controller: _eid,
          hint: '15 letters and digits',
          uppercase: true,
          maxLength: 15,
          validator: (v) => RegExp(r'^[A-Za-z0-9]{15}$').hasMatch((v ?? '').trim()) ? null : 'An Enrolment ID is 15 letters and digits.',
        ),
        _button(state, 'Verify PAN'),
      ],
    );
  }

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
      );

  Widget _verifiedCard(BusinessCheck check) {
    final summary = check.summary;
    final isGst = check.isGst;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified, color: AppColors.success, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(isGst ? 'GST verified' : 'PAN verified · selling without GST',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
                  ),
                  TextButton(onPressed: _change, child: const Text('Change')),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                isGst
                    ? 'GST number and business name are locked in step 2.'
                    : 'The checked details are now locked in step 2.',
                style: const TextStyle(fontSize: 12, color: AppColors.slate500),
              ),
              const SizedBox(height: 6),
              for (final e in summary.entries) _row(e.key, e.value),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: widget.onNext, child: const Text('Continue to details'))),
      ],
    );
  }

  Widget _row(String k, String val) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 110, child: Text(k, style: const TextStyle(fontSize: 12, color: AppColors.slate500))),
            Expanded(child: Text(val, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900))),
          ],
        ),
      );
}
