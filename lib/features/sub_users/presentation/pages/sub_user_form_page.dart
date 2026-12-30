import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/widgets/auth_field.dart';
import '../../domain/entities/sub_user.dart';
import '../bloc/sub_user_form_cubit.dart';

/// Adding a staff login, or changing one ([subUserId] given).
class SubUserFormPage extends StatelessWidget {
  const SubUserFormPage({super.key, this.subUserId});
  final String? subUserId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SubUserFormCubit>(param1: subUserId)..load(),
      child: BlocBuilder<SubUserFormCubit, SubUserFormState>(
        builder: (context, s) => TkScaffold(
          title: subUserId == null ? 'Add sub user' : 'Edit ${s.data?.user?.name ?? 'sub user'}',
          route: AppRoutes.subUsers,
          isRoot: false,
          body: s.data == null
              ? TkLoadOrRetry(error: s.error, onRetry: context.read<SubUserFormCubit>().load)
              : _SubUserForm(data: s.data!, saving: s.saving),
        ),
      ),
    );
  }
}

class _SubUserForm extends StatefulWidget {
  const _SubUserForm({required this.data, required this.saving});
  final SubUserFormData data;
  final bool saving;

  @override
  State<_SubUserForm> createState() => _SubUserFormState();
}

class _SubUserFormState extends State<_SubUserForm> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final _user = widget.data.user;
  late final _name = TextEditingController(text: _user?.name);
  late final _mobile = TextEditingController(text: _user?.mobile);
  late final _email = TextEditingController(text: _user?.email);
  late bool _active = _user?.active ?? true;
  late final Set<String> _given = {...?_user?.permissions};

  /// What the server refused: field -> (the value sent, why). Shown until that value is changed.
  Map<String, (String, String)> _refused = const {};

  List<PermissionSection> get _sections => widget.data.sections;
  bool get _all => _sections.every((s) => _given.contains(s.key));

  @override
  void dispose() {
    _scroll.dispose();
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    super.dispose();
  }

  String? _refusal(String field, String value) {
    final r = _refused[field];
    return r != null && r.$1 == value ? r.$2 : null;
  }

  /// Marks what is wrong; the fields are at the top, so go there when something is.
  bool _valid() {
    final ok = _formKey.currentState!.validate();
    if (!ok) _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    return ok;
  }

  Future<void> _save() async {
    if (!_valid()) return;
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    final draft = SubUserDraft(
      name: _name.text.trim(),
      mobile: _mobile.text.trim(),
      email: _email.text.trim(),
      active: _active,
      permissions: [for (final s in _sections) if (_given.contains(s.key)) s.key],
    );
    final (saved, message, errors) = await context.read<SubUserFormCubit>().save(draft);
    if (saved) say(message);
    if (!mounted) return;
    if (saved) return context.canPop() ? context.pop() : context.go(AppRoutes.subUsers);
    final sent = {'name': draft.name, 'mobile': draft.mobile, 'email': draft.email};
    _refused = {for (final e in errors.entries) if (sent.containsKey(e.key)) e.key: (sent[e.key]!, e.value)};
    // Said at its field when it has one; a message there would cover the save button.
    if (_valid()) say(errors.isEmpty ? message : errors.values.first);
  }

  void _toggle(String key) => setState(() => _given.contains(key) ? _given.remove(key) : _given.add(key));

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Only basic details are needed. They log in with a code sent to their mobile number.',
                style: TextStyle(fontSize: 12.5, color: AppColors.slate500, height: 1.4)),
            const SizedBox(height: 12),
            TkCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Basic details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                  const SizedBox(height: 14),
                  AuthField(
                    label: 'Name',
                    controller: _name,
                    hint: 'Full name',
                    required: true,
                    maxLength: 191,
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Name is required' : _refusal('name', v!.trim()),
                  ),
                  AuthField(
                    label: 'Mobile number',
                    controller: _mobile,
                    hint: '10 digit mobile number',
                    prefixText: '+91 ',
                    required: true,
                    digitsOnly: true,
                    keyboardType: TextInputType.phone,
                    maxLength: 10,
                    validator: (v) => RegExp(r'^[0-9]{10}$').hasMatch((v ?? '').trim())
                        ? _refusal('mobile', v!.trim())
                        : 'The mobile number must be 10 digits.',
                  ),
                  AuthField(
                    label: 'Email',
                    controller: _email,
                    hint: 'name@example.com',
                    required: true,
                    keyboardType: TextInputType.emailAddress,
                    maxLength: 255,
                    validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+$').hasMatch((v ?? '').trim())
                        ? _refusal('email', v!.trim())
                        : 'Enter a valid email address.',
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.slateBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEDF2F7)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Can log in', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                              Text('Switch off to stop their login without removing them.',
                                  style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                            ],
                          ),
                        ),
                        Switch(value: _active, onChanged: (v) => setState(() => _active = v)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TkCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('What they can open', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _all ? _given.clear() : _given.addAll(_sections.map((s) => s.key))),
                        child: Text(_all ? 'Clear all' : 'Select all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final s in _sections) _section(s),
                  const SizedBox(height: 4),
                  const Text('The dashboard and notifications are always open. Only you can add or change sub users.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate500, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: widget.saving ? null : _save,
                child: Text(widget.saving ? 'Saving...' : (_user == null ? 'Add sub user' : 'Save changes')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(PermissionSection s) {
    final on = _given.contains(s.key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _toggle(s.key),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: on ? AppColors.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? AppColors.primary : const Color(0xFFE2E8F0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(on ? Icons.check_box : Icons.check_box_outline_blank, size: 22, color: on ? AppColors.primary : AppColors.slate500),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                    Text(s.hint, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
