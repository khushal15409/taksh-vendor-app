import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../../auth/presentation/bloc/registration_cubit.dart';
import '../../../auth/presentation/bloc/registration_state.dart';
import '../../../auth/presentation/widgets/auth_field.dart';
import '../../../auth/presentation/widgets/upload_tile.dart';
import '../../../auth/presentation/widgets/verify_strip.dart';
import '../../data/provider_repository.dart';
import '../bloc/load_cubit.dart';
import '../widgets/pick_field.dart';
import '../widgets/provider_bits.dart';

/// Adds a service provider, or edits one: the web form's five steps, checks and texts. Closes with the
/// provider's id once it is saved.
class ProviderFormPage extends StatelessWidget {
  const ProviderFormPage({super.key, this.providerId});

  /// Null adds a new one.
  final String? providerId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<LoadCubit<ProviderFormData>>(param1: providerId)..load(),
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(providerId == null ? 'Add Service Provider' : 'Edit Service Provider'),
            leading: Builder(
              builder: (context) => IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Back', onPressed: () => _close(context)),
            ),
          ),
          body: BlocBuilder<LoadCubit<ProviderFormData>, LoadState<ProviderFormData>>(
            builder: (context, s) => s.data == null
                ? TkLoadOrRetry(error: s.error, onRetry: context.read<LoadCubit<ProviderFormData>>().load)
                : _ProviderForm(data: s.data!, providerId: providerId),
          ),
        ),
      );
}

void _close(BuildContext context, [int? id]) =>
    context.canPop() ? context.pop(id) : context.go(id == null ? AppRoutes.salesmanProviders : AppRoutes.salesmanProviderOf(id));

/// One pincode of one service.
class _AreaRow {
  _AreaRow([this.serviceId, String pincode = '']) : pincode = TextEditingController(text: pincode);
  int? serviceId;
  final TextEditingController pincode;
  String get pin => pincode.text.trim();
  bool get isBlank => serviceId == null && pin.isEmpty;
}

class _ProviderForm extends StatefulWidget {
  const _ProviderForm({required this.data, required this.providerId});
  final ProviderFormData data;
  final String? providerId;

  @override
  State<_ProviderForm> createState() => _ProviderFormState();
}

class _ProviderFormState extends State<_ProviderForm> {
  static const _steps = ['Basic Information', 'Services & Areas', 'KYC', 'Bank Details', 'Status'];

  /// Which step a refused field is on; anything else is on the first.
  static int _stepOf(String field) => switch (field) {
        'status' => 4,
        _ when field.startsWith('bank_') => 3,
        _ when field.startsWith('services') || field.startsWith('areas') => 1,
        'profile_image' => 0,
        _ when field.endsWith('_file') || field == 'aadhaar_number' || field == 'pan_number' => 2,
        _ => 0,
      };

  final _repo = sl<ProviderRepository>();
  final _scroll = ScrollController();
  final _forms = [for (final _ in _steps) GlobalKey<FormState>()];

  late final ServiceProviderDetail? _old = widget.data.provider;
  late final Map<String, TextEditingController> _text = {
    'name': _c(_old?.provider.name),
    'mobile': _c(_old?.provider.mobile),
    'email': _c(_old?.email),
    'pincode': _c(_old?.provider.pincode),
    'address': _c(_old?.address),
    'aadhaar_number': _c(),
    'pan_number': _c(),
    'bank_account_holder': _c(_old?.bank?.holder),
    'bank_name': _c(_old?.bank?.bank),
    'bank_account_number': _c(),
    'bank_ifsc': _c(_old?.bank?.ifsc),
  };
  static TextEditingController _c([String? text]) => TextEditingController(text: text);

  // A new provider starts on the first state, as on the web.
  late int? _state = _old == null ? widget.data.options.states.firstOrNull?.id : _old.stateId;
  late int? _city = _old?.cityId;
  List<ProviderOption> _cities = const [];
  bool _citiesLoading = false;
  String? _citiesError;

  late final Set<int> _services = {for (final s in _old?.services ?? const <ProviderService>[]) if (s.assignable) s.id};
  late final List<_AreaRow> _areas = [
    // The areas of a service that can no longer be ticked are kept by the server.
    for (final a in _old?.areas ?? const <ProviderArea>[])
      if (_services.contains(a.serviceId))
        for (final pin in a.pincodes) _AreaRow(a.serviceId, pin),
  ];

  final Map<String, PickedDoc> _files = {};
  late bool _active = _old?.provider.active ?? true;
  VerifyUi _bankCheck = const VerifyUi();

  int _step = 0;
  final Set<int> _errored = {};
  bool _saving = false;

  /// What the server refused, by field, until that field is changed.
  Map<String, String> _refused = {};

  @override
  void initState() {
    super.initState();
    if (_areas.isEmpty) _areas.add(_AreaRow());
    if (_state != null) _loadCities();
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final c in _text.values) {
      c.dispose();
    }
    for (final a in _areas) {
      a.pincode.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCities() async {
    final state = _state!;
    setState(() {
      _cities = const [];
      _citiesLoading = true;
      _citiesError = null;
    });
    final r = await _repo.cities(state);
    if (!mounted || state != _state) return;
    setState(() {
      _citiesLoading = false;
      r.fold((f) => _citiesError = f.message, (list) => _cities = list);
    });
  }

  /* ------------------------------------------------------------ checks */

  String _v(String field) => _text[field]!.text.trim();

  bool get _bankStarted =>
      ['bank_account_holder', 'bank_name', 'bank_account_number', 'bank_ifsc'].any((f) => _v(f).isNotEmpty) ||
      _files.containsKey('bank_proof_file');

  /// The web form's own texts.
  String? _check(String field) {
    final v = _v(field);
    String? pattern(String p, String text) => RegExp(p).hasMatch(v) ? null : text;
    String? bank() => _bankStarted ? 'This field is required when adding bank details.' : null;
    return switch (field) {
      'name' => v.isEmpty ? 'Provider name is required.' : null,
      'mobile' => v.isEmpty ? 'Mobile number is required.' : pattern(r'^[0-9]{10,15}$', 'Mobile must be 10 to 15 digits.'),
      'email' => v.isEmpty ? null : pattern(r'^[^@\s]+@[^@\s]+\.[^@\s]+$', 'Enter a valid email address.'),
      'pincode' => v.isEmpty ? 'Pincode is required.' : pattern(r'^[0-9]{6}$', 'Pincode must be 6 digits.'),
      'address' => v.isEmpty ? 'Address is required.' : null,
      'aadhaar_number' => v.isEmpty ? null : pattern(r'^[0-9]{12}$', 'Aadhaar number must be exactly 12 digits.'),
      'pan_number' => v.isEmpty ? null : pattern(r'^[A-Z]{5}[0-9]{4}[A-Z]$', 'PAN must be in the format AAAAA9999A.'),
      'bank_account_holder' || 'bank_name' => v.isEmpty ? bank() : null,
      'bank_account_number' => v.isEmpty
          ? (_old?.bank == null ? bank() : null)
          : pattern(r'^[0-9]{9,18}$', 'Account number must be 9 to 18 digits.'),
      'bank_ifsc' => v.isEmpty ? bank() : pattern(r'^[A-Z]{4}0[A-Z0-9]{6}$', 'IFSC must be in the format AAAA0XXXXXX.'),
      _ => null,
    };
  }

  String? _checkAreaService(_AreaRow r) => r.serviceId == null && r.pin.isNotEmpty ? 'Select a service for this pincode.' : null;

  String? _checkAreaPin(_AreaRow r) {
    if (r.isBlank) return null;
    if (!RegExp(r'^[0-9]{6}$').hasMatch(r.pin)) return 'Enter a valid 6-digit pincode.';
    final same = _areas.where((o) => o.serviceId == r.serviceId && o.pin == r.pin).length;
    return r.serviceId != null && same > 1 ? 'This pincode is already added for this service.' : null;
  }

  bool _validate(int step) {
    final ok = _forms[step].currentState!.validate();
    ok ? _errored.remove(step) : _errored.add(step);
    return ok;
  }

  void _go(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() => _validate(_step) ? _go(_step + 1) : setState(() {});

  /// The field was changed, so what the server said about it no longer counts.
  void _changed(String field) {
    if (_refused.remove(field) != null) setState(() {});
  }

  /* ------------------------------------------------------------ server */

  Future<void> _verifyBank() async {
    final account = _v('bank_account_number'), ifsc = _v('bank_ifsc');
    if (account.isEmpty || !RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(ifsc)) {
      return say(context, 'Enter the account number and IFSC first.');
    }
    setState(() => _bankCheck = const VerifyUi(VerifyStatus.busy, 'Checking…'));
    final r = await _repo.verifyBank(account: account, ifsc: ifsc, name: _v('bank_account_holder'), providerId: widget.providerId);
    if (!mounted) return;
    final same = account == _v('bank_account_number') && ifsc == _v('bank_ifsc');
    setState(() => _bankCheck = same ? verifyUiOf(r) : _again);
  }

  static const _again = VerifyUi(VerifyStatus.warn, 'Details changed — verify again.');

  void _bankChanged(String field) {
    _changed(field);
    // The other bank fields become required (or stop being so); and an earlier tick no longer applies.
    setState(() {
      if (_bankCheck.status != VerifyStatus.idle && _bankCheck.status != VerifyStatus.busy) _bankCheck = _again;
    });
  }

  Future<void> _submit() async {
    var bad = -1;
    for (var i = 0; i < _steps.length; i++) {
      if (!_validate(i) && bad < 0) bad = i;
    }
    if (bad >= 0) return _go(bad);

    setState(() => _saving = true);
    final r = await _repo.save(widget.providerId, files: _files, fields: {
      for (final t in _text.keys) t: _v(t),
      'state_id': _state,
      'city_id': _city,
      'status': _active ? 'active' : 'inactive',
      for (final (i, id) in _services.indexed) 'services[$i]': id,
      for (final (i, a) in _areas.indexed)
        if (!a.isBlank) ...{'areas[$i][service_id]': a.serviceId, 'areas[$i][pincode]': a.pin},
    });
    if (!mounted) return;
    setState(() => _saving = false);
    r.fold(_failed, (saved) {
      say(context, saved.$2);
      _close(context, saved.$1);
    });
  }

  void _failed(Failure f) {
    final fields = f is ValidationFailure ? f.fieldErrors : const <String, String>{};
    if (fields.isEmpty) return say(context, f.message);

    final steps = {for (final k in fields.keys) _stepOf(k)}.toList()..sort();
    _errored.addAll(steps);
    _refused = {...fields};
    _go(steps.first);
    say(context, fields.length > 1 ? '${fields.length} fields need your attention.' : fields.values.first);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Puts the texts under their fields.
      for (final s in steps) {
        _forms[s].currentState?.validate();
      }
    });
  }

  /* ------------------------------------------------------------ screen */

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _stepper(),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Column(
                    children: [
                      for (final (i, step) in [_basic, _servicesAndAreas, _kyc, _bank, _status].indexed)
                        Visibility(
                          visible: _step == i,
                          maintainState: true,
                          child: Form(
                            key: _forms[i],
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: step()),
                          ),
                        ),
                      const SizedBox(height: 6),
                      _buttons(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_saving)
            Container(
              color: Colors.white.withValues(alpha: 0.85),
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 14),
                  Text('Saving Service Provider...', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      );

  /// Done steps can be tapped to go back; one with a mistake in it is red.
  Widget _stepper() => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderHeader),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, label) in _steps.indexed)
              Expanded(
                child: InkWell(
                  onTap: i < _step ? () => _go(i) : null,
                  child: Column(
                    children: [
                      _dot(i),
                      const SizedBox(height: 6),
                      Text(label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: i == _step ? FontWeight.w700 : FontWeight.w600,
                              color: i == _step ? AppColors.slate900 : AppColors.textMuted)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _dot(int i) {
    final wrong = i != _step && _errored.contains(i);
    final done = i < _step;
    final filled = wrong || done || i == _step;
    return CircleAvatar(
      radius: 15,
      backgroundColor: wrong ? AppColors.danger : (filled ? AppColors.primary : const Color(0xFFEEF0F4)),
      child: done && !wrong
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : Text('${i + 1}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: filled ? Colors.white : AppColors.textMuted)),
    );
  }

  Widget _buttons() {
    final last = _step == _steps.length - 1;
    return Row(
      children: [
        Expanded(
          child: _step == 0
              ? OutlinedButton(onPressed: () => _close(context), child: const Text('Cancel'))
              : OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                  onPressed: () => _go(_step - 1),
                  child: const Text('Previous', maxLines: 1),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: ElevatedButton(onPressed: _saving ? null : (last ? _submit : _next), child: Text(last ? 'Submit' : 'Next')),
        ),
      ],
    );
  }

  Widget _title(String title, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            const SizedBox(height: 4),
            Text(text, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.slate500)),
          ],
        ),
      );

  Widget _help(String text) =>
      Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.slate500)));

  Widget _error(String text) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.danger)));

  Widget _field(
    String name,
    String label, {
    bool required = false,
    bool digits = false,
    bool upper = false,
    TextInputType? keyboard,
    int? max,
    int lines = 1,
    String? hint,
    ValueChanged<String>? onChanged,
  }) =>
      AuthField(
        label: label,
        controller: _text[name],
        required: required,
        digitsOnly: digits,
        uppercase: upper,
        keyboardType: digits ? TextInputType.number : keyboard,
        maxLength: max,
        maxLines: lines,
        hint: hint,
        validator: (_) => _refused[name] ?? _check(name),
        onChanged: onChanged ?? (_) => _changed(name),
      );

  Widget _upload(String name, String label, {List<String> types = const ['jpg', 'jpeg', 'png', 'pdf'], int maxMb = 5, Widget? onFile}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UploadTile(
            label: label,
            value: [if (_files[name] != null) _files[name]!],
            extensions: types,
            maxMb: maxMb,
            onChanged: (docs) => setState(() {
              _refused.remove(name);
              docs.isEmpty ? _files.remove(name) : _files[name] = docs.first;
            }),
          ),
          if (_refused[name] != null) _error(_refused[name]!),
          if (onFile != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: onFile),
        ],
      );

  Widget _viewLink(String text, Object document) => InkWell(
        onTap: () => openProviderFile(context, _old!.provider.id, document),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
      );

  List<Widget> _basic() => [
        _title('Basic Information', 'Name, contact and address of the provider'),
        _field('name', 'Provider Name', required: true, max: 255),
        _field('mobile', 'Mobile', required: true, digits: true, max: 15),
        _field('email', 'Email', keyboard: TextInputType.emailAddress, max: 255),
        _field('pincode', 'Pincode', required: true, digits: true, max: 6),
        _field('address', 'Address', required: true, lines: 2, max: 1000),
        PickField(
          key: const ValueKey('state'),
          label: 'State',
          hint: 'Select state',
          required: true,
          options: widget.data.options.states,
          value: _state,
          validator: () => _refused['state_id'] ?? (_state == null ? 'Please select a state.' : null),
          onChanged: (id) {
            if (id == _state) return;
            _changed('state_id');
            _state = id;
            _city = null;
            _loadCities();
          },
        ),
        const SizedBox(height: 14),
        PickField(
          key: const ValueKey('city'),
          label: 'City',
          hint: 'Select city',
          required: true,
          loading: _citiesLoading,
          options: _cities,
          value: _city,
          validator: () => _refused['city_id'] ?? (_city == null ? 'Please select a city.' : null),
          onChanged: (id) => setState(() {
            _refused.remove('city_id');
            _city = id;
          }),
        ),
        if (_citiesError != null)
          Row(
            children: [
              Expanded(child: Text(_citiesError!, style: const TextStyle(fontSize: 12, color: AppColors.danger))),
              TextButton(onPressed: _loadCities, child: const Text('Try again')),
            ],
          ),
        const SizedBox(height: 14),
        if ((_old?.provider.image ?? '').isNotEmpty && _files['profile_image'] == null)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: ProviderPhoto(_old!.provider, size: 56)),
        _upload('profile_image', 'Profile Image', types: const ['jpg', 'jpeg', 'png', 'webp'], maxMb: 2),
      ];

  List<Widget> _servicesAndAreas() {
    final options = widget.data.options.services;
    final kept = [for (final s in _old?.services ?? const <ProviderService>[]) if (!s.assignable) s.name];
    return [
      _title('Services *', 'Services this provider can take. Only active services are listed'),
      FormField<void>(
        validator: (_) =>
            _refused['services'] ?? (_services.isEmpty ? 'Select at least one service.' : null),
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (options.isEmpty) _help('No active services right now. Ask admin to activate one first.'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in options)
                  FilterChip(
                    label: Text(s.name),
                    selected: _services.contains(s.id),
                    selectedColor: AppColors.primarySoft,
                    checkmarkColor: AppColors.primaryDark,
                    backgroundColor: Colors.white,
                    side: BorderSide(color: _services.contains(s.id) ? AppColors.primary : AppColors.border),
                    labelStyle: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _services.contains(s.id) ? AppColors.primaryDark : AppColors.slate700),
                    onSelected: (on) {
                      setState(() {
                        _refused.remove('services');
                        if (on) {
                          _services.add(s.id);
                        } else {
                          _services.remove(s.id);
                          // Its pincodes stay typed, but need another service.
                          for (final a in _areas) {
                            if (a.serviceId == s.id) a.serviceId = null;
                          }
                        }
                      });
                      if (field.hasError) field.validate();
                    },
                  ),
              ],
            ),
            if (field.errorText != null) Padding(padding: const EdgeInsets.only(top: 6), child: _error(field.errorText!)),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _help('Only active services can be selected. Unticking a service unassigns it.'),
      if (kept.isNotEmpty) _help('Also assigned (no longer assignable, kept as is): ${kept.join(', ')}'),
      const Divider(height: 12),
      const SizedBox(height: 10),
      _title(
        'Service Areas',
        'Add the pincodes where the provider serves each selected service. One row per pincode; use "Add more" for extra '
            'pincodes. Pincodes must exist in the pincode master and be active.',
      ),
      if (_refused['areas'] != null) _error(_refused['areas']!),
      for (final (i, row) in _areas.indexed) _areaRow(i, row, [for (final s in options) if (_services.contains(s.id)) s]),
      TextButton.icon(
        onPressed: () => setState(() => _areas.add(_AreaRow())),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Add more'),
      ),
    ];
  }

  Widget _areaRow(int i, _AreaRow row, List<ProviderOption> services) => Padding(
        key: ObjectKey(row),
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: PickField(
                hint: 'Select service',
                options: services,
                value: row.serviceId,
                validator: () => _refused['areas_${i}_service_id'] ?? _checkAreaService(row),
                onChanged: (id) => setState(() {
                  _refused.remove('areas_${i}_service_id');
                  _refused.remove('areas_${i}_pincode');
                  row.serviceId = id;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: TextFormField(
                controller: row.pincode,
                maxLength: 6,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(hintText: 'Pincode', counterText: '', errorMaxLines: 4),
                validator: (_) => _refused['areas_${i}_pincode'] ?? _checkAreaPin(row),
                onChanged: (_) => _changed('areas_${i}_pincode'),
              ),
            ),
            IconButton(tooltip: 'Remove', onPressed: () => _removeArea(row), icon: const Icon(Icons.close, size: 20, color: AppColors.slate500)),
          ],
        ),
      );

  void _removeArea(_AreaRow row) => setState(() {
        // The rows below move up, so the server's texts would sit on the wrong ones.
        _refused.removeWhere((k, _) => k.startsWith('areas_'));
        _areas.remove(row);
        if (_areas.isEmpty) _areas.add(_AreaRow());
      });

  List<Widget> _kyc() {
    ProviderDocument? doc(String type) => _old?.documents.where((d) => d.type == type).firstOrNull;
    Widget file(String type, String label) {
      final d = doc(type);
      return _upload(
        '${type}_file',
        label,
        onFile: d == null || !d.hasFile
            ? null
            : Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                const Text('On file', style: TextStyle(fontSize: 13, color: AppColors.slate500)),
                DocumentBadge(d.status),
                _viewLink('View', d.id!),
              ]),
      );
    }

    String hint(String type, String none) => (doc(type)?.number ?? '').isEmpty ? none : doc(type)!.number;
    return [
      _title('KYC', 'Numbers are encrypted and shown masked. JPG, PNG or PDF, max 5 MB'),
      _help('Leave a field blank to keep what is on file. A new or replaced file goes back to review.'),
      _field('aadhaar_number', 'Aadhaar Number', digits: true, max: 12, hint: hint('aadhaar', '12 digits')),
      file('aadhaar', 'Aadhaar Card'),
      _field('pan_number', 'PAN Number', upper: true, max: 10, hint: hint('pan', 'AAAAA9999A')),
      file('pan', 'PAN Card'),
      file('address_proof', 'Address Proof'),
      file('photo', 'Photo'),
      file('other', 'Other Document'),
    ];
  }

  List<Widget> _bank() => [
        _title('Bank Details', 'Used for future settlements. Optional, but complete if started'),
        _help('If you fill any bank field, holder, bank, account number and IFSC are all needed.'),
        _field('bank_account_holder', 'Account Holder', max: 255, onChanged: (_) => _bankChanged('bank_account_holder')),
        _field('bank_name', 'Bank Name', max: 255),
        _field('bank_account_number', 'Account Number',
            digits: true, max: 18, hint: _old?.bank?.number, onChanged: (_) => _bankChanged('bank_account_number')),
        _field('bank_ifsc', 'IFSC Code', upper: true, max: 11, onChanged: (_) => _bankChanged('bank_ifsc')),
        VerifyStrip(label: 'Verify this account', ui: _bankCheck, onVerify: _verifyBank),
        _upload('bank_proof_file', 'Cancelled Cheque / Bank Proof',
            onFile: _old?.bank?.hasProof ?? false ? _viewLink('View current proof', 'bank') : null),
      ];

  List<Widget> _status() => [
        _title('Status', 'Availability and verification'),
        const Text('Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
        const SizedBox(height: 8),
        Row(
          children: [
            TkToggle(value: _active, onChanged: (on) => setState(() => _active = on)),
            const SizedBox(width: 10),
            Text(_active ? 'Active' : 'Inactive', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
          ],
        ),
        if (_refused['status'] != null) _error(_refused['status']!),
        const SizedBox(height: 18),
        const Text('Verification Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
        const SizedBox(height: 8),
        VerificationBadge(_old?.provider.verification ?? ProviderVerification.pending),
        const SizedBox(height: 8),
        _help('Admin approves or rejects the provider once the KYC is reviewed.'),
      ];
}
