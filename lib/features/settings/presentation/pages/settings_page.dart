import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../../auth/presentation/bloc/registration_state.dart' show VerifyStatus;
import '../../../auth/presentation/widgets/auth_field.dart';
import '../../../auth/presentation/widgets/business_check_form.dart';
import '../../../auth/presentation/widgets/upload_tile.dart';
import '../../../auth/presentation/widgets/verify_strip.dart';
import '../../domain/entities/business_profile.dart';
import '../bloc/settings_cubit.dart';

/// Supplier, GST and PAN details: the same page as the vendor web panel's Settings, live from the API.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<SettingsCubit>()..load(), child: const _SettingsView());
  }
}

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Opens a paper in the phone's browser / viewer.
Future<void> _openFile(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) _say(context, 'Could not open the file.');
}

class _SettingsView extends StatefulWidget {
  const _SettingsView();

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return TkScaffold(
      title: 'Settings',
      route: AppRoutes.settings,
      isRoot: true,
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, s) {
          final p = s.profile;
          if (p == null) return _waiting(s, cubit);
          return Column(
            children: [
              const SizedBox(height: 12),
              TkTabPills(
                labels: const ['Supplier Details', 'GST Details', 'PAN Details'],
                selected: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    final error = await cubit.load();
                    if (error != null && context.mounted) _say(context, error);
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: TkCard(
                      padding: const EdgeInsets.all(20),
                      // All three stay alive, so nothing typed is lost by looking at another tab.
                      child: Column(
                        children: [
                          for (final (i, tab) in [
                            _Supplier(key: ValueKey(p.supplier), details: p.supplier),
                            _GstTab(key: ValueKey((p.plan, p.gstNumber, s.gstSaves)), state: s),
                            _PanTab(key: ValueKey((p.panNumber, p.panVerified, p.panLocked, s.panSaves)), state: s),
                          ].indexed)
                            Offstage(offstage: i != _tab, child: tab),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _waiting(SettingsState s, SettingsCubit cubit) => Center(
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

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.sub, {this.verified});
  final String title;
  final String sub;
  final bool? verified;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900))),
              if (verified != null)
                TkBadge(verified! ? 'Verified' : 'Not verified', color: verified! ? AppColors.success : AppColors.warning),
            ],
          ),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
        ],
      ),
    );
  }
}

/// What the server refused.
class _Errors extends StatelessWidget {
  const _Errors(this.errors);
  final Iterable<String> errors;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in errors.toSet())
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(e, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.danger)),
            ),
        ],
      );
}

/// "View current certificate" with its review state.
class _PaperLink extends StatelessWidget {
  const _PaperLink(this.label, this.paper);
  final String label;
  final PaperOnFile? paper;

  @override
  Widget build(BuildContext context) {
    final p = paper;
    if (p == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () => _openFile(context, p.url),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Flexible(
                child: Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF2563EB))),
              ),
              const SizedBox(width: 8),
              TkBadge(p.verified ? 'Verified' : 'Pending Review', color: p.verified ? AppColors.success : AppColors.warning),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton(this.label, {required this.saving, required this.onSave});
  final String label;
  final bool saving;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(onPressed: onSave, child: Text(saving ? 'Saving...' : label)),
        ),
      );
}

/* ---------------------------------------------------------------- Supplier */

/// Read only, as on the web.
class _Supplier extends StatelessWidget {
  const _Supplier({super.key, required this.details});
  final SupplierDetails details;

  @override
  Widget build(BuildContext context) {
    final d = details;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Heading('Supplier Details', 'Business / legal information about your store.'),
        for (final (label, value, lines) in [
          ('Vendor / Legal Name', d.legalName, 1),
          ('Owner Name', d.ownerName, 1),
          ('Shop Name', d.shopName, 1),
          ('Business Email', d.email, 1),
          ('Business Mobile', d.mobile, 1),
          ('Pincode', d.pincode, 1),
          ('Registered Address', d.address, 3),
          ('Shop Address', d.shopAddress, 3),
        ]) ...[
          TkTextField(label: label, initialValue: value, readOnly: true, maxLines: lines),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/* ---------------------------------------------------------------- GST */

class _GstTab extends StatefulWidget {
  const _GstTab({super.key, required this.state});
  final SettingsState state;

  @override
  State<_GstTab> createState() => _GstTabState();
}

class _GstTabState extends State<_GstTab> {
  final _gst = TextEditingController();
  final _eid = TextEditingController();
  List<PickedDoc> _gstFile = const [];
  List<PickedDoc> _eidFile = const [];

  SettingsCubit get _cubit => context.read<SettingsCubit>();

  @override
  void initState() {
    super.initState();
    _fill();
  }

  @override
  void didUpdateWidget(_GstTab old) {
    super.didUpdateWidget(old);
    if (old.state.plan != widget.state.plan) _fill();
  }

  /// What the check holds goes into the form. A GST number is left out when selling without GST.
  void _fill() {
    final plan = widget.state.plan;
    // Without a check (or once one is dropped) it is the number on file.
    _gst.text = plan == null ? widget.state.profile!.gstNumber : (plan.isGst ? plan.fill['gst_number'] ?? '' : '');
    _eid.text = plan?.fill['eid_number'] ?? '';
    if (plan != null && plan.isGst) _eidFile = const [];
    if (plan != null && !plan.isGst) _gstFile = const [];
  }

  @override
  void dispose() {
    _gst.dispose();
    _eid.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context); // a saved form is built anew
    final (_, message) = await _cubit.saveGst(_gst.text.trim(), {
      if (_gstFile.isNotEmpty) 'gst_file': _gstFile.first,
      if (_eidFile.isNotEmpty) 'non_gst_file': _eidFile.first,
    });
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading('GST Details', 'GST registration information.', verified: s.profile!.plan != null),
        if (s.asking) _question(s) else ..._form(s),
      ],
    );
  }

  Widget _question(SettingsState s) {
    final p = s.profile!;
    final fill = p.plan?.fill ?? const <String, String>{};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BusinessCheckForm(
          checking: s.checking,
          onGst: _cubit.checkGst,
          onNonGst: _cubit.checkNonGst,
          note: 'Both work. What we check here is filled into the GST details and locked.',
          seed: {
            'gstin': p.gstNumber,
            'pan': p.panNumber,
            'name': p.supplier.ownerName,
            'email': p.supplier.email,
            'pincode': fill['owner_pincode'] ?? '',
          },
        ),
        if (s.checkError != null) ...[const SizedBox(height: 12), _Errors([s.checkError!])],
        Center(
          child: TextButton(
            onPressed: s.checking ? null : _cubit.keep,
            child: Text(p.plan != null ? 'Keep the checked details' : 'Skip for now and fill in by hand'),
          ),
        ),
      ],
    );
  }

  List<Widget> _form(SettingsState s) {
    final p = s.profile!;
    final plan = s.plan;
    final maxMb = plan == null ? 5 : 15; // the server's limits
    final busy = s.saving != null;
    return [
      if (plan != null)
        BusinessCheckCard(check: plan, lockedIn: 'below', onChange: busy ? null : _cubit.ask)
      else
        _notChecked(busy),
      const SizedBox(height: 16),
      _Errors(s.gstErrors.values),
      if (plan == null || plan.isGst) ...[
        AuthField(
          label: 'GST Number',
          controller: _gst,
          hint: 'e.g. 22AAAAA0000A1Z5',
          uppercase: true,
          maxLength: 15,
          readOnly: plan != null,
        ),
        UploadTile(label: 'GST Certificate', value: _gstFile, maxMb: maxMb, onChanged: (d) => setState(() => _gstFile = d)),
        _PaperLink('View current certificate', p.gstFile),
      ],
      if (plan == null || !plan.isGst) ...[
        AuthField(label: 'Non-GST EID Number', controller: _eid, hint: 'Filled in by the business check', readOnly: true),
        UploadTile(label: 'EID Certificate', value: _eidFile, maxMb: maxMb, onChanged: (d) => setState(() => _eidFile = d)),
        _PaperLink('View current certificate', p.eidFile),
      ],
      _SaveButton('Save GST Details', saving: s.saving == SettingsForm.gst, onSave: busy ? null : _save),
    ];
  }

  Widget _notChecked(bool busy) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.slateBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('GST not checked yet', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.slate900)),
            const SizedBox(height: 2),
            const Text('Run the check to fill in and lock the GST or EID details.',
                style: TextStyle(fontSize: 12, color: AppColors.slate500)),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: busy ? null : _cubit.ask, child: const Text('Run the check')),
          ],
        ),
      );
}

/* ---------------------------------------------------------------- PAN */

class _PanTab extends StatefulWidget {
  const _PanTab({super.key, required this.state});
  final SettingsState state;

  @override
  State<_PanTab> createState() => _PanTabState();
}

class _PanTabState extends State<_PanTab> {
  final _formKey = GlobalKey<FormState>();
  late final _pan = TextEditingController(text: widget.state.profile!.panNumber);
  List<PickedDoc> _file = const [];

  static final _format = RegExp(r'^[A-Za-z]{5}[0-9]{4}[A-Za-z]$');

  SettingsCubit get _cubit => context.read<SettingsCubit>();

  @override
  void dispose() {
    _pan.dispose();
    super.dispose();
  }

  void _verify() {
    final pan = _pan.text.trim();
    if (!_format.hasMatch(pan)) return _say(context, 'A PAN looks like ABCDE1234F.');
    _cubit.verifyPan(pan);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context); // a saved form is built anew
    final (_, message) = await _cubit.savePan(_pan.text.trim(), {if (_file.isNotEmpty) 'pan_document': _file.first});
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.profile!;
    final busy = s.saving != null || s.panUi.status == VerifyStatus.busy;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Heading('PAN Details', 'PAN / business tax information.', verified: p.panVerified),
          _Errors(s.panErrors.values),
          AuthField(
            label: 'PAN Number',
            controller: _pan,
            hint: 'e.g. ABCDE1234F',
            uppercase: true,
            maxLength: 10,
            readOnly: p.panLocked,
            helper: p.panLocked ? 'Locked by your non-GST check. To change it, run the check again under GST Details.' : null,
            onChanged: (_) => _cubit.panChanged(),
            validator: (v) {
              final pan = (v ?? '').trim();
              return pan.isEmpty || _format.hasMatch(pan) ? null : 'A PAN looks like ABCDE1234F.';
            },
          ),
          VerifyStrip(label: 'Verify PAN', ui: s.panUi, onVerify: busy ? null : _verify),
          UploadTile(label: 'PAN Card', value: _file, maxMb: 5, onChanged: (d) => setState(() => _file = d)),
          _PaperLink('View current PAN card', p.panFile),
          _SaveButton('Save PAN Details', saving: s.saving == SettingsForm.pan, onSave: busy ? null : _save),
        ],
      ),
    );
  }
}
