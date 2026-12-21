import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/sub_users_mock.dart';
import '../../domain/entities/sub_user.dart';

class SubUsersPage extends StatefulWidget {
  const SubUsersPage({super.key});

  @override
  State<SubUsersPage> createState() => _SubUsersPageState();
}

class _SubUsersPageState extends State<SubUsersPage> {
  late List<SubUser> users;
  late Map<String, bool> active;

  @override
  void initState() {
    super.initState();
    users = List<SubUser>.from(mockSubUsers);
    active = {for (final u in mockSubUsers) u.id: u.active};
  }

  Future<void> _confirmDelete(SubUser u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete sub user?'),
        content: Text('${u.name} will no longer be able to sign in.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true) setState(() => users.removeWhere((x) => x.id == u.id));
  }

  String _label(String key) {
    for (final s in permissionSections) {
      if (s.key == key) return s.label;
    }
    return key;
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Sub Users',
      route: AppRoutes.subUsers,
      isRoot: true,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.subUserAdd),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add sub user'),
      ),
      body: users.isEmpty
          ? const TkEmptyState(message: 'No sub users yet. Add staff who can sign in with limited access.', icon: Icons.group_outlined)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final u = users[i];
                final on = active[u.id] ?? u.active;
                return TkCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.subUsers.withValues(alpha: 0.12),
                            child: Text(u.name.substring(0, 1), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.subUsers)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                                Text('+91 ${u.mobile}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                Text(u.email, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          Switch(
                            value: on,
                            onChanged: (v) => setState(() => active[u.id] = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final p in u.permissions) TkBadge(_label(p), color: AppColors.primaryDark),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () => context.push(AppRoutes.subUserEditOf(u.id)),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: () => _confirmDelete(u),
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                            label: const Text('Delete', style: TextStyle(color: AppColors.danger)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
