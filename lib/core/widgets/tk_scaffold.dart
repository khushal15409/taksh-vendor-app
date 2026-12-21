import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_routes.dart';
import '../theme/app_colors.dart';
import 'menu_items.dart';

/// Page frame, copied from the web panel's mobile layout.
///
/// Root pages (isRoot: true): sticky header with the Standard / 30 min catalogue
/// switches, notification bell and avatar (no menu button, no title), the page
/// title as an in-page heading, and a bottom bar with Dashboard / Products /
/// Inventory / Orders / Reviews / More. "More" opens a popup from the bottom right
/// with the remaining menu items and Logout. There is no side drawer.
///
/// Detail / form pages (isRoot: false): plain app bar with a back button.
class TkScaffold extends StatelessWidget {
  const TkScaffold({
    super.key,
    required this.title,
    required this.body,
    this.route = '',
    this.isRoot = true,
    // Kept so existing pages compile; the switches are now always in the root header.
    this.showCatalogueSwitches = false,
    this.actions = const [],
    this.floatingActionButton,
    this.bottom,
    this.backgroundColor,
  });

  final String title;
  final Widget body;
  final String route;
  final bool isRoot;
  final bool showCatalogueSwitches;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (!isRoot) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: Text(title),
          shape: const Border(bottom: BorderSide(color: AppColors.borderHeader)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.dashboard),
          ),
          actions: actions,
          bottom: bottom,
        ),
        body: body,
        floatingActionButton: floatingActionButton,
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _TopHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.slate900),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            if (bottom != null) bottom!,
            Expanded(child: body),
          ],
        ),
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: TkBottomNav(currentRoute: route),
    );
  }
}

/// White sticky header: catalogue switches, bell with badge, avatar.
class _TopHeader extends StatefulWidget {
  const _TopHeader();

  @override
  State<_TopHeader> createState() => _TopHeaderState();
}

class _TopHeaderState extends State<_TopHeader> {
  bool standard = true;
  bool quick = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.borderHeader)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _pill('Standard', standard, (v) => setState(() => standard = v)),
          const SizedBox(width: 8),
          _pill('30 min', quick, (v) => setState(() => quick = v)),
          const SizedBox(width: 8),
          const _BellButton(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderSoft),
            ),
            child: const CircleAvatar(
              radius: 17,
              backgroundImage: AssetImage('assets/images/avatar_placeholder.png'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, bool on, ValueChanged<bool> onChanged) {
    final color = on ? AppColors.success : AppColors.danger;
    return InkWell(
      borderRadius: BorderRadius.circular(40),
      onTap: () => onChanged(!on),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: AppColors.borderSoft),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 20,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
              alignment: on ? Alignment.centerLeft : Alignment.centerRight,
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push(AppRoutes.notifications),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: AppColors.borderSoft),
            ),
            child: const Icon(Icons.notifications_none, size: 20, color: AppColors.slate700),
          ),
        ),
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            constraints: const BoxConstraints(minWidth: 16),
            height: 16,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: const Text('5', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

/// Bottom bar: 5 tabs + "More" popup (same items as the web mobile nav).
class TkBottomNav extends StatelessWidget {
  const TkBottomNav({super.key, required this.currentRoute});
  final String currentRoute;

  static const _tabs = <_Tab>[
    _Tab('Dashboard', Icons.home_outlined, AppColors.primary, AppRoutes.dashboard),
    _Tab('Products', Icons.inventory_2_outlined, AppColors.products, AppRoutes.products),
    _Tab('Inventory', Icons.move_to_inbox_outlined, AppColors.inventory, AppRoutes.inventory),
    _Tab('Orders', Icons.assignment_outlined, AppColors.orders, AppRoutes.orders),
    _Tab('Reviews', Icons.star_outline, AppColors.reviews, AppRoutes.reviews),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = _tabs.map((t) => t.route).toSet();
    final moreItems = vendorMenu.where((m) => !primary.contains(m.route)).toList();

    return Container(
      padding: EdgeInsets.fromLTRB(8, 8, 8, MediaQuery.of(context).padding.bottom > 8 ? MediaQuery.of(context).padding.bottom : 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          for (final t in _tabs)
            Expanded(
              child: _NavItem(
                label: t.label,
                icon: t.icon,
                color: t.color,
                active: currentRoute == t.route,
                onTap: () {
                  if (currentRoute != t.route) context.go(t.route);
                },
              ),
            ),
          Expanded(
            child: PopupMenuButton<String>(
              position: PopupMenuPosition.over,
              offset: const Offset(0, -8),
              color: Colors.white,
              elevation: 8,
              constraints: const BoxConstraints.tightFor(width: 224),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppColors.border),
              ),
              onSelected: (route) {
                if (route == AppRoutes.login) {
                  context.go(AppRoutes.login);
                } else if (route != currentRoute) {
                  context.go(route);
                }
              },
              itemBuilder: (_) => [
                for (final m in moreItems)
                  PopupMenuItem<String>(
                    value: m.route,
                    height: 40,
                    child: Row(
                      children: [
                        Icon(m.icon, size: 18, color: currentRoute == m.route ? AppColors.primary : m.color),
                        const SizedBox(width: 10),
                        Text(
                          m.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: currentRoute == m.route ? FontWeight.w600 : FontWeight.w400,
                            color: currentRoute == m.route ? AppColors.primary : AppColors.textBody,
                          ),
                        ),
                      ],
                    ),
                  ),
                const PopupMenuDivider(height: 8),
                const PopupMenuItem<String>(
                  value: AppRoutes.login,
                  height: 40,
                  child: Row(
                    children: [
                      Icon(Icons.logout, size: 18, color: AppColors.danger),
                      SizedBox(width: 10),
                      Text(
                        'Logout',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
              child: _NavItem(
                label: 'More',
                icon: Icons.more_horiz,
                color: AppColors.slate500,
                active: !primary.contains(currentRoute) && currentRoute.isNotEmpty,
                onTap: null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.color, this.route);
  final String label;
  final IconData icon;
  final Color color;
  final String route;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.active,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: active ? AppColors.primary : color),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                color: active ? AppColors.primary : AppColors.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
