import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../routing/app_routes.dart';
import '../theme/app_colors.dart';
import 'menu_items.dart';

/// Page frame, styled like the vendor web panel: a flat white header (logo, bell, profile) with a
/// thin border, a light grey page, white cards, and a white bottom bar whose active tab is tinted orange.
///
/// Root pages (isRoot: true): header + page title + bottom bar with Dashboard / Products / Inventory /
/// Orders / Reviews / More ("More" opens a grouped menu). No side drawer.
/// Detail / form pages (isRoot: false): plain app bar with a back button.
class TkScaffold extends StatelessWidget {
  const TkScaffold({
    super.key,
    required this.title,
    required this.body,
    this.route = '',
    this.isRoot = true,
    this.showCatalogueSwitches = false,
    this.topExtra,
    this.actions = const [],
    this.floatingActionButton,
    this.bottom,
    this.backgroundColor,
  });

  final String title;
  final Widget body;
  final String route;
  final bool isRoot;

  /// Shows the Standard / 30 min catalogue switches under the title.
  final bool showCatalogueSwitches;

  /// Optional card shown above the page title (dashboard status card).
  final Widget? topExtra;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    if (!isRoot) {
      return Scaffold(
        backgroundColor: backgroundColor ?? AppColors.background,
        appBar: AppBar(
          title: Text(title),
          systemOverlayStyle: SystemUiOverlayStyle.dark,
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: backgroundColor ?? AppColors.background,
        body: Column(
          children: [
            const _TopBar(),
            if (topExtra != null) Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 0), child: topExtra),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.slate900),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            if (showCatalogueSwitches)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: CatalogueSwitchesBar(),
              ),
            if (bottom != null) bottom!,
            Expanded(child: body),
          ],
        ),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: TkBottomNav(currentRoute: route),
      ),
    );
  }
}

/// Flat white header like the web panel's: logo on the left, bell and profile on the right.
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.borderHeader)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Image.asset('assets/images/logo.png', height: 34, filterQuality: FilterQuality.high),
              const Spacer(),
              const _BellButton(),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(3, 3, 8, 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.line),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.slateBg,
                      backgroundImage: AssetImage('assets/images/avatar_placeholder.png'),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.slate500),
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
              border: Border.all(color: AppColors.line),
            ),
            child: const Icon(Icons.notifications_none, size: 21, color: AppColors.slate700),
          ),
        ),
        Positioned(
          right: -3,
          top: -3,
          child: Container(
            constraints: const BoxConstraints(minWidth: 17),
            height: 17,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(9)),
            alignment: Alignment.center,
            child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

/// "Standard" and "30 min" catalogue switches (same function as before, web-panel look).
class CatalogueSwitchesBar extends StatefulWidget {
  const CatalogueSwitchesBar({super.key});

  @override
  State<CatalogueSwitchesBar> createState() => _CatalogueSwitchesBarState();
}

class _CatalogueSwitchesBarState extends State<CatalogueSwitchesBar> {
  bool standard = true;
  bool quick = true;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _pill('Standard', standard, (v) => setState(() => standard = v))),
        const SizedBox(width: 10),
        Expanded(child: _pill('30 min', quick, (v) => setState(() => quick = v))),
      ],
    );
  }

  Widget _pill(String label, bool on, ValueChanged<bool> onChanged) {
    final color = on ? AppColors.successDeep : AppColors.danger;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => onChanged(!on),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 20,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
          ],
        ),
      ),
    );
  }
}

/// Bottom bar: 5 tabs + "More" menu. White, thin top border; the active tab is tinted orange (as on the web panel).
class TkBottomNav extends StatelessWidget {
  const TkBottomNav({super.key, required this.currentRoute});
  final String currentRoute;

  static const _tabs = <_Tab>[
    _Tab('Dashboard', Icons.home_outlined, Icons.home_rounded, AppRoutes.dashboard),
    _Tab('Products', Icons.inventory_2_outlined, Icons.inventory_2, AppRoutes.products),
    _Tab('Inventory', Icons.widgets_outlined, Icons.widgets, AppRoutes.inventory),
    _Tab('Orders', Icons.assignment_outlined, Icons.assignment, AppRoutes.orders, dot: true),
    _Tab('Reviews', Icons.star_outline, Icons.star, AppRoutes.reviews),
  ];

  /// "More" menu groups, separated by dividers.
  static const List<List<String>> _moreGroups = [
    [AppRoutes.kpi, AppRoutes.attributes, AppRoutes.supplies],
    [AppRoutes.returns, AppRoutes.wallet, AppRoutes.bank],
    [AppRoutes.settings, AppRoutes.support, AppRoutes.documentation, AppRoutes.subUsers],
  ];

  @override
  Widget build(BuildContext context) {
    final primary = _tabs.map((t) => t.route).toSet();
    final bottomPad = MediaQuery.of(context).padding.bottom;

    VendorMenuItem byRoute(String r) => vendorMenu.firstWhere((m) => m.route == r);

    final entries = <PopupMenuEntry<String>>[];
    for (var g = 0; g < _moreGroups.length; g++) {
      if (g > 0) entries.add(const PopupMenuDivider(height: 8));
      for (final r in _moreGroups[g]) {
        final m = byRoute(r);
        final active = currentRoute == r;
        entries.add(
          PopupMenuItem<String>(
            value: r,
            height: 44,
            child: Row(
              children: [
                IconTile(icon: m.icon, color: active ? AppColors.primary : m.color, size: 32),
                const SizedBox(width: 12),
                Text(
                  m.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? AppColors.primary : AppColors.slate900,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    entries.add(const PopupMenuDivider(height: 8));
    entries.add(
      const PopupMenuItem<String>(
        value: AppRoutes.login,
        height: 44,
        child: Row(
          children: [
            IconTile(icon: Icons.logout, color: AppColors.danger, size: 32),
            SizedBox(width: 12),
            Text('Logout', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.danger)),
          ],
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(8, 6, 8, bottomPad > 6 ? bottomPad : 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderHeader)),
        boxShadow: [BoxShadow(color: Color(0x0F0F172A), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: Row(
        children: [
          for (final t in _tabs)
            Expanded(
              child: _NavItem(
                label: t.label,
                icon: currentRoute == t.route ? t.activeIcon : t.icon,
                active: currentRoute == t.route,
                dot: t.dot,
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
              shadowColor: const Color(0x330F172A),
              constraints: const BoxConstraints.tightFor(width: 240),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.line),
              ),
              onSelected: (route) {
                if (route == AppRoutes.login) {
                  // Logout: clears the token on the server and the phone; the router returns to login.
                  context.read<AuthBloc>().add(const AuthLogoutRequested());
                } else if (route != currentRoute) {
                  context.go(route);
                }
              },
              itemBuilder: (_) => entries,
              child: _NavItem(
                label: 'More',
                icon: Icons.apps,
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
  const _Tab(this.label, this.icon, this.activeIcon, this.route, {this.dot = false});
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final bool dot;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    this.dot = false,
  });
  final String label;
  final IconData icon;
  final bool active;
  final bool dot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.slate500;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 23, color: color),
                if (dot)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
