import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/mock/register_mock.dart';
import 'auth_field.dart';

/// Step 1: GST / non-GST business check.
class RegisterBusinessStep extends StatefulWidget {
  const RegisterBusinessStep({super.key, required this.onNext});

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
  MockVerifiedBusiness? _verified;

  @override
  void dispose() {
    for (final c in [_gstin, _pan, _name, _email, _pincode, _district, _city, _building, _street, _eid]) {
      c.dispose();
    }
    super.dispose();
  }

  void _verify() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_hasGst && _state == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a state')));
      return;
    }
    setState(() => _verified = _hasGst ? kMockGstBusiness : kMockNonGstBusiness);
  }

  @override
  Widget build(BuildContext context) {
    final verified = _verified;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Do you have a GST number?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900)),
        const SizedBox(height: 4),
        const Text('Both work. What we check here is filled into step 2 and locked.',
            style: TextStyle(fontSize: 13, color: AppColors.slate500)),
        const SizedBox(height: 14),
        _choice('Yes, I have GST', 'Enter the GSTIN. GST number and business name come from the GST network.', 'GSTIN',
            _hasGst, verified == null ? () => setState(() => _hasGst = true) : null),
        const SizedBox(height: 10),
        _choice('No, I do not have GST', 'Sell without GST using an Enrolment ID (EID).', 'PAN + EID', !_hasGst,
            verified == null ? () => setState(() => _hasGst = false) : null),
        const SizedBox(height: 16),
        if (verified != null)
          _verifiedCard(verified)
        else
          Form(key: _formKey, child: _hasGst ? _gstForm() : _nonGstForm()),
      ],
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
            Icon(on ? Icons.radio_button_checked : Icons.radio_button_off,
                color: on ? AppColors.primary : AppColors.slate500),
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
              child: Text(tag,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.slate700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gstForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthField(
          label: 'GSTIN',
          controller: _gstin,
          hint: '24ABCDE1234F1Z5',
          uppercase: true,
          maxLength: 15,
          validator: (v) => (v ?? '').trim().length == 15 ? null : 'GSTIN must be 15 characters',
        ),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _verify, child: const Text('Verify GSTIN'))),
      ],
    );
  }

  Widget _nonGstForm() {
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
          validator: (v) => (v ?? '').trim().length == 10 ? null : 'PAN must be 10 characters',
        ),
        AuthField(label: 'Name as per PAN', controller: _name, required: true),
        AuthField(label: 'Email', controller: _email, keyboardType: TextInputType.emailAddress, required: true),
        _h('Address'),
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: DropdownButtonFormField<String>(
            value: _state,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'State'),
            hint: const Text('Choose a state'),
            items: [for (final s in kIndianStates) DropdownMenuItem(value: s, child: Text(s))],
            onChanged: (v) => setState(() => _state = v),
          ),
        ),
        AuthField(
            label: 'Pincode',
            controller: _pincode,
            keyboardType: TextInputType.number,
            digitsOnly: true,
            maxLength: 6,
            required: true),
        AuthField(label: 'District', controller: _district, required: true),
        AuthField(label: 'City', controller: _city, required: true),
        AuthField(label: 'Room / floor / building', controller: _building),
        AuthField(label: 'Street / locality / landmark', controller: _street),
        _h('Enrolment ID'),
        AuthField(
          label: 'EID number',
          controller: _eid,
          hint: '15 letters and digits',
          uppercase: true,
          maxLength: 15,
          validator: (v) => (v ?? '').trim().length == 15 ? null : 'EID must be 15 characters',
        ),
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _verify, child: const Text('Verify PAN'))),
      ],
    );
  }

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.slate900)),
      );

  Widget _verifiedCard(MockVerifiedBusiness v) {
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
                    child: Text('${v.type} - verified',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF15803D))),
                  ),
                  TextButton(onPressed: () => setState(() => _verified = null), child: const Text('Change')),
                ],
              ),
              const SizedBox(height: 6),
              _row(v.idLabel, v.idValue),
              _row('Name', v.name),
              _row('Address', v.address),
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
            SizedBox(width: 70, child: Text(k, style: const TextStyle(fontSize: 12, color: AppColors.slate500))),
            Expanded(
              child: Text(val,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900)),
            ),
          ],
        ),
      );
}
