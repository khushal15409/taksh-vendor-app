import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/indian_states.dart';
import '../../domain/entities/registration.dart';
import 'auth_field.dart';

/// "Do you have a GST number?": the choice and that path's fields (the web form's "gst plan" block).
/// Used by the registration and by Settings; what happens with the check is up to the caller.
class BusinessCheckForm extends StatefulWidget {
  const BusinessCheckForm({
    super.key,
    required this.checking,
    required this.onGst,
    required this.onNonGst,
    this.states = kIndianStates,
    this.passed,
    this.seed = const {},
    this.note = 'Both work. What we check here is filled into step 2 and locked.',
  });

  final bool checking;
  final ValueChanged<String> onGst;
  final ValueChanged<Map<String, String>> onNonGst;
  final List<String> states;

  /// Shown instead of the fields once the check has passed; the choice is then fixed.
  final Widget? passed;

  /// Values to start the fields from: gstin, pan, name, email, pincode.
  final Map<String, String> seed;

  /// The line under the question.
  final String note;

  @override
  State<BusinessCheckForm> createState() => _BusinessCheckFormState();
}

class _BusinessCheckFormState extends State<BusinessCheckForm> {
  final _formKey = GlobalKey<FormState>();
  late final _gstin = TextEditingController(text: widget.seed['gstin']);
  late final _pan = TextEditingController(text: widget.seed['pan']);
  late final _name = TextEditingController(text: widget.seed['name']);
  late final _email = TextEditingController(text: widget.seed['email']);
  late final _pincode = TextEditingController(text: widget.seed['pincode']);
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
    if (_hasGst) {
      widget.onGst(_gstin.text.trim().toUpperCase());
    } else {
      widget.onNonGst({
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

  @override
  Widget build(BuildContext context) {
    final open = widget.passed == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Do you have a GST number?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
        const SizedBox(height: 4),
        Text(widget.note,
            style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
        const SizedBox(height: 14),
        _choice('Yes, I have GST', 'Enter the GSTIN. GST number and business name come from the GST network.', 'GSTIN',
            _hasGst, open ? () => setState(() => _hasGst = true) : null),
        const SizedBox(height: 10),
        _choice('No, I do not have GST', 'Sell without GST using an Enrolment ID (EID).', 'PAN + EID', !_hasGst,
            open ? () => setState(() => _hasGst = false) : null),
        const SizedBox(height: 16),
        widget.passed ?? Form(key: _formKey, child: _hasGst ? _gstForm() : _nonGstForm()),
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

  Widget _button(String label) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: widget.checking ? null : _verify,
          child: widget.checking
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : Text(label),
        ),
      );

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
          validator: (v) => RegExp(r'^[0-9]{2}[A-Za-z0-9]{13}$').hasMatch((v ?? '').trim())
              ? null
              : 'A GSTIN is 15 characters, like 24ABCDE1234F1Z5.',
        ),
        _button('Verify GSTIN'),
      ],
    );
  }

  String? _required(String label, String? v) => (v ?? '').trim().isEmpty ? '$label is required' : null;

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
            items: [for (final s in widget.states) DropdownMenuItem(value: s, child: Text(s))],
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
        _button('Verify PAN'),
      ],
    );
  }

  Widget _h(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
      );
}

/// What a passed check holds, with "Change" to run it again.
class BusinessCheckCard extends StatelessWidget {
  const BusinessCheckCard({super.key, required this.check, required this.onChange, required this.lockedIn});
  final BusinessCheck check;
  final VoidCallback? onChange;

  /// Where the checked values are locked, e.g. "in step 2".
  final String lockedIn;

  @override
  Widget build(BuildContext context) {
    return Container(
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
                child: Text(check.isGst ? 'GST verified' : 'PAN verified · selling without GST',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
              ),
              TextButton(onPressed: onChange, child: const Text('Change')),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            check.isGst
                ? 'GST number and business name are locked $lockedIn.'
                : 'The checked details are now locked $lockedIn.',
            style: const TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
          const SizedBox(height: 6),
          for (final e in check.summary.entries) _row(e.key, e.value),
        ],
      ),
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
