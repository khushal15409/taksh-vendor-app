import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/sub_users_mock.dart';
import '../../domain/entities/sub_user.dart';

class SubUserFormPage extends StatefulWidget {
  const SubUserFormPage({super.key, this.subUserId});

  final String? subUserId;

  @override
  State<SubUserFormPage> createState() => _SubUserFormPageState();
}

class _SubUserFormPageState extends State<SubUserFormPage> {
  late final TextEditingController name;
  late final TextEditingController mobile;
  late final TextEditingController email;
  bool active = true;
  final Set<String> perms = <String>{};

  bool get isEdit => widget.subUserId != null;

  @override
  void initState() {
    super.initState();
    SubUser? existing;
    if (widget.subUserId != null) {
      for (final u in mockSubUsers) {
        if (u.id == widget.subUserId) existing = u;
      }
    }
    name = TextEditingController(text: existing?.name ?? '');
    mobile = TextEditingController(text: existing?.mobile ?? '');
    email = TextEditingController(text: existing?.email ?? '');
    active = existing?.active ?? true;
    if (existing != null) perms.addAll(existing.permissions);
  }

  @override
  void dispose() {
    name.dispose();
    mobile.dispose();
    email.dispose();
    super.dispose();
  }

  void _save() {
    String? error;
    if (name.text.trim().isEmpty) {
      error = 'Name is required';
    } else if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile.text.trim())) {
      error = 'Enter a 10 digit mobile number';
    } else if (!email.text.contains('@')) {
      error = 'Enter a valid email';
    } else if (perms.isEmpty) {
      error = 'Pick at least one section this person can use';
    }
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(isEdit ? 'Sub user updated (demo)' : 'Sub user added (demo)')));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.subUsers);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: isEdit ? 'Edit sub user' : 'Add sub user',
      route: AppRoutes.subUsers,
      isRoot: false,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TkCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TkTextField(label: 'Name *', hint: 'Full name', controller: name, maxLength: 191),
                const SizedBox(height: 12),
                TkTextField(
                  label: 'Mobile number *',
                  hint: '10 digit mobile number',
                  controller: mobile,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  prefixIcon: Icons.phone_outlined,
                ),
                const SizedBox(height: 12),
                TkTextField(
                  label: 'Email *',
                  hint: 'name@example.com',
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: 255,
                ),
                const SizedBox(height: 16),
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
                            Text('Turn off to block sign-in without deleting', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                          ],
                        ),
                      ),
                      Switch(value: active, onChanged: (v) => setState(() => active = v)),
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
                      child: Text('What can they use?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        if (perms.length == permissionSections.length) {
                          perms.clear();
                        } else {
                          perms.addAll(permissionSections.map((s) => s.key));
                        }
                      }),
                      child: Text(perms.length == permissionSections.length ? 'Clear all' : 'Select all'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final s in permissionSections)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() {
                        if (perms.contains(s.key)) {
                          perms.remove(s.key);
                        } else {
                          perms.add(s.key);
                        }
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: perms.contains(s.key) ? const Color(0xFFFFF7E6) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: perms.contains(s.key) ? AppColors.primary : const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              perms.contains(s.key) ? Icons.check_box : Icons.check_box_outline_blank,
                              size: 22,
                              color: perms.contains(s.key) ? AppColors.primary : AppColors.slate500,
                            ),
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
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: TkButton(isEdit ? 'Save changes' : 'Add sub user', onPressed: _save)),
        ],
      ),
    );
  }
}
