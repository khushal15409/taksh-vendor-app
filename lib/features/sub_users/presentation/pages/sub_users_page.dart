import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/sub_user.dart';
import '../bloc/sub_users_cubit.dart';

/// The shop's staff logins: the same page as the vendor web panel's Sub Users, live from the API.
class SubUsersPage extends StatelessWidget {
  const SubUsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<SubUsersCubit>()..load(), child: const _SubUsersView());
  }
}

class _SubUsersView extends StatelessWidget {
  const _SubUsersView();

  void _say(BuildContext context, String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _setActive(BuildContext context, SubUser u, bool active) async {
    final message = await context.read<SubUsersCubit>().setActive(u, active: active);
    if (context.mounted) _say(context, message);
  }

  Future<void> _remove(BuildContext context, SubUser u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${u.name.isEmpty ? 'this sub user' : u.name}?'),
        content: const Text('They will no longer be able to log in.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final message = await context.read<SubUsersCubit>().remove(u);
    if (context.mounted) _say(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SubUsersCubit>();
    return BlocBuilder<SubUsersCubit, SubUsersState>(
      builder: (context, s) {
        final users = s.users;
        return TkScaffold(
          title: 'Sub Users',
          route: AppRoutes.subUsers,
          isRoot: true,
          floatingActionButton: users == null
              ? null
              : FloatingActionButton.extended(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  onPressed: () => context.push(AppRoutes.subUserAdd),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(users.isEmpty ? 'Add your first sub user' : 'Add sub user'),
                ),
          body: users == null
              ? TkLoadOrRetry(error: s.error, onRetry: cubit.load)
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    final error = await cubit.load();
                    if (error != null && context.mounted) _say(context, error);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                    children: [
                      const Text(
                        'Staff who help run your shop. Each one logs in with their own mobile number and sees only the sections you allow.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.slate500, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      if (users.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: TkEmptyState(
                            icon: Icons.group_outlined,
                            message: 'No sub users yet\n'
                                'Add a staff member, choose what they can open, and they can log in with their own mobile number.',
                          ),
                        ),
                      for (final u in users)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SubUserCard(
                            user: u,
                            // The sections' own order, as on the web.
                            sections: [for (final x in s.sections) if (u.permissions.contains(x.key)) x.label],
                            busy: s.busy.contains(u.id),
                            onActive: (v) => _setActive(context, u, v),
                            onRemove: () => _remove(context, u),
                          ),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _SubUserCard extends StatelessWidget {
  const _SubUserCard({
    required this.user,
    required this.sections,
    required this.busy,
    required this.onActive,
    required this.onRemove,
  });
  final SubUser user;
  final List<String> sections;
  final bool busy;
  final ValueChanged<bool> onActive;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final u = user;
    String text(String v) => v.isEmpty ? '\u2014' : v;
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.subUsers.withValues(alpha: 0.12),
                child: Text(u.name.isEmpty ? '?' : u.name.characters.first.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.subUsers)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(text(u.name), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                    Text(u.mobile.isEmpty ? '\u2014' : '+91 ${u.mobile}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    Text(text(u.email), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Column(
                children: [
                  Switch(value: u.active, onChanged: busy ? null : onActive),
                  Text(u.active ? 'Active' : 'Switched off',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: u.active ? const Color(0xFF15803D) : AppColors.slate500)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (sections.isEmpty) const TkBadge('Dashboard only'),
              for (final label in sections) TkBadge(label, color: AppColors.primaryDark),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: busy ? null : () => context.push(AppRoutes.subUserEditOf(u.id)),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: busy ? null : onRemove,
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                label: const Text('Remove', style: TextStyle(color: AppColors.danger)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
