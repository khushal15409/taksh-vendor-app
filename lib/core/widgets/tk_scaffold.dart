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
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 22,
                          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.slate900),
                          ),
                        ),
                      ],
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

/// Header: soft white-to-cream gradient, logo on the left, bell and profile ring on the right,
/// and a thin orange gradient line along the bottom edge.
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Colors.white, Color(0xFFFFF6E8)],
        ),
        boxShadow: [BoxShadow(color: Color(0x120F172A), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Image.asset('assets/images/logo.png', height: 34, filterQuality: FilterQuality.high),
                  const Spacer(),
                  const _BellButton(),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, Color(0xFFFFC65C)],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const CircleAvatar(
                        radius: 15,
                        backgroundColor: AppColors.slateBg,
                        backgroundImage: AssetImage('assets/images/avatar_placeholder.png'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 3,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.primary, Color(0xFFFFC65C), AppColors.primarySoft]),
              ),
            ),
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
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.push(AppRoutes.notifications),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: AppColors.primarySoft,
              border: Border.all(color: const Color(0xFFFFE2B8)),
            ),
            child: const Icon(Icons.notifications_none, size: 21, color: AppColors.primaryDark),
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
        Expanded(child: _pill('Standard', standard, (v) => _confirm('Standard', v, () => standard = v))),
        const SizedBox(width: 10),
        Expanded(child: _pill('30 min', quick, (v) => _confirm('30 min', v, () => quick = v))),
      ],
    );
  }

  /// Asks first; the switch only changes when the vendor confirms.
  Future<void> _confirm(String label, bool turnOn, VoidCallback apply) async {
    final what = label == '30 min' ? '30 min delivery' : 'Standard delivery';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(turnOn ? 'Turn on $what?' : 'Turn off $what?',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        content: Text(
          turnOn
              ? 'Customers will be able to order your $what products again.'
              : 'Customers will not be able to order your $what products until you turn it back on.',
          style: const TextStyle(fontSize: 14, color: AppColors.slate700),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, go back')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: turnOn ? AppColors.successDeep : AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(turnOn ? 'Yes, turn on' : 'Yes, turn off'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) setState(apply);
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
    _Tab('Dashboard', Icons.home_outlined, Icons.home_outlined, AppRoutes.dashboard, color: AppColors.primary),
    _Tab('Products', Icons.view_in_ar_outlined, Icons.view_in_ar_outlined, AppRoutes.products, color: Color(0xFF7C3AED)),
    _Tab('Inventory', Icons.move_to_inbox_outlined, Icons.move_to_inbox_outlined, AppRoutes.inventory, color: Color(0xFF16A34A)),
    _Tab('Orders', Icons.assignment_outlined, Icons.assignment_outlined, AppRoutes.orders, color: Color(0xFF9333EA), dot: true),
    _Tab('Reviews', Icons.star_border_rounded, Icons.star_border_rounded, AppRoutes.reviews, color: Color(0xFFDB2777)),
  ];

  /// "More" menu groups, separated by dividers.
  static const List<List<String>> _moreGroups = [
    [AppRoutes.kpi, AppRoutes.attributes, AppRoutes.supplies],
    [AppRoutes.returns, AppRoutes.wallet, AppRoutes.bank],
    [AppRoutes.settings, AppRoutes.support, AppRoutes.documentation, AppRoutes.subUsers],
  ];

  @override
  Widget build(BuildContext context) {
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

    final count = _tabs.length + 1; // 5 tabs + More
    var selected = _tabs.indexWhere((t) => t.route == currentRoute);
    if (selected < 0) selected = currentRoute.isNotEmpty ? count - 1 : -1; // a "More" page lights More

    Widget item(int i) {
      final active = selected == i;
      final more = i == count - 1;
      final tab = more ? null : _tabs[i];
      final child = _NavItem(
        label: more ? 'More' : tab!.label,
        icon: more ? Icons.more_horiz : (active ? tab!.activeIcon : tab!.icon),
        color: more ? AppColors.slate500 : tab!.color,
        active: active,
        dot: more ? false : tab!.dot,
        onTap: more
            ? null
            : () {
                if (currentRoute != tab!.route) context.go(tab.route);
              },
      );
      if (!more) return Expanded(child: child);
      return Expanded(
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
          child: child,
        ),
      );
    }

    // Same bottom bar as the web panel on a phone: flat white, the active tab is a tinted rounded
    // square that holds its icon and its name, every tab has its own icon colour.
    return Container(
      padding: EdgeInsets.fromLTRB(8, 8, 8, bottomPad > 8 ? bottomPad : 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.borderHeader)),
        boxShadow: [BoxShadow(color: Color(0x0F0F172A), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: Row(children: [for (var i = 0; i < count; i++) item(i)]),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.activeIcon, this.route, {required this.color, this.dot = false});
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final bool dot;
  final Color color;
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.active,
    required this.onTap,
    this.dot = false,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool active;
  final bool dot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 24, color: color),
                if (dot)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
