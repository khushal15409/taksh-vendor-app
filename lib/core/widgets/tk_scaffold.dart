import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/vendor_session.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/notifications/presentation/widgets/unread_count.dart';
import '../di/injector.dart';
import '../routing/app_routes.dart';
import '../theme/app_colors.dart';
import 'menu_items.dart';

/// Page frame, styled like the vendor web panel: the same header on every screen (logo on the left,
/// Standard / 30 min switches on the right), a light grey page, white cards, and a white bottom bar whose active tab is tinted orange.
///
/// Root pages (isRoot: true): header + page title + bottom bar with Dashboard / Products / Inventory /
/// Orders / Notifications / More ("More" opens a grouped menu). No side drawer.
/// Detail / form pages (isRoot: false): same header, back button next to the title, no bottom bar.
class TkScaffold extends StatelessWidget {
  const TkScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.titleArt,
    this.route = '',
    this.isRoot = true,
    this.topExtra,
    this.actions = const [],
    this.floatingActionButton,
    this.bottom,
    this.backgroundColor,
  });

  final String title;
  final Widget body;

  /// Small line under the title (dashboard welcome).
  final String? subtitle;

  /// Picture on the right of the title (dashboard shop).
  final Widget? titleArt;
  final String route;
  final bool isRoot;

  /// Optional card shown above the page title (dashboard status card).
  final Widget? topExtra;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: backgroundColor ?? AppColors.background,
        body: Column(
          children: [
            const _TopBar(),
            if (topExtra != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: topExtra,
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isRoot ? 16 : 6,
                isRoot ? 10 : 4,
                16,
                8,
              ),
              child: Row(
                children: [
                  if (isRoot) ...[
                    Container(
                      width: 4,
                      height: subtitle == null ? 22 : 42,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ] else
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Back',
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.dashboard),
                    ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (subtitle == null)
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.slate900,
                            ),
                          )
                        else
                          // Welcome block: each text stays on its one line, shrinking on small phones.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: AppColors.slate900,
                              ),
                            ),
                          ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              subtitle!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.slate700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (titleArt != null) ...[
                    const SizedBox(width: 8),
                    titleArt!,
                  ],
                  ...actions,
                ],
              ),
            ),
            if (bottom != null) bottom!,
            // The header already covers the status bar, so the body must not add that space again.
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: body,
              ),
            ),
          ],
        ),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: isRoot ? TkBottomNav(currentRoute: route) : null,
      ),
    );
  }
}

/// Who is signed in, when the app is running (a page on its own in a test has nobody).
VendorSession? get _session => sl.isRegistered<AuthBloc>() ? sl<AuthBloc>().state.session : null;
bool get _isSalesman => _session?.isSalesman ?? false;

/// Pale blue app header with the vendor logo and catalogue controls.
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFBDE7F8), Color(0xFFDDF3FB)],
        ),
        border: Border(bottom: BorderSide(color: Color(0x1A075A9B))),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
          child: Row(
            children: [
              Image.asset(
                'assets/images/logo.png',
                height: 36,
                filterQuality: FilterQuality.high,
              ),
              // The switches are about a shop's own products; a salesman has none.
              if (!_isSalesman) ...[
                const SizedBox(width: 12),
                Container(width: 1, height: 34, color: const Color(0xFFD5DDE8)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                      width: 140,
                      child: CatalogueSwitchesBar(compact: true),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Standard" and "30 min" catalogue switches (same function as before, web-panel look).
class CatalogueSwitchesBar extends StatelessWidget {
  const CatalogueSwitchesBar({super.key, this.compact = false});

  /// Small version for the header.
  final bool compact;

  /// Shared, so every screen's header shows the same on / off state.
  static final ValueNotifier<bool> _standard = ValueNotifier<bool>(true);
  static final ValueNotifier<bool> _quick = ValueNotifier<bool>(true);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_standard, _quick]),
      builder: (context, _) => Row(
        children: [
          Expanded(
            child: _pill(
              'Standard',
              _standard.value,
              (v) => _confirm(context, 'Standard', v, _standard),
            ),
          ),
          SizedBox(width: compact ? 6 : 10),
          Expanded(
            child: _pill(
              '30 min',
              _quick.value,
              (v) => _confirm(context, '30 min', v, _quick),
            ),
          ),
        ],
      ),
    );
  }

  /// Asks first; the switch only changes when the vendor confirms.
  Future<void> _confirm(
    BuildContext context,
    String label,
    bool turnOn,
    ValueNotifier<bool> target,
  ) async {
    final what = label == '30 min' ? '30 min delivery' : 'Standard delivery';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          turnOn ? 'Turn on $what?' : 'Turn off $what?',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          turnOn
              ? 'Customers will be able to order your $what products again.'
              : 'Customers will not be able to order your $what products until you turn it back on.',
          style: const TextStyle(fontSize: 14, color: AppColors.slate700),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, go back'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: turnOn
                  ? AppColors.successDeep
                  : AppColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(turnOn ? 'Yes, turn on' : 'Yes, turn off'),
          ),
        ],
      ),
    );
    if (ok == true) target.value = turnOn;
  }

  /// No box behind it: a sliding switch whose knob carries the delivery icon, with the name under it.
  Widget _pill(String label, bool on, ValueChanged<bool> onChanged) {
    final color = on ? AppColors.successDeep : AppColors.danger;
    final icon = label == '30 min' ? Icons.bolt : Icons.local_shipping_rounded;
    return Semantics(
      toggled: on,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!on),
        child: SizedBox(
          height: 40,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 48,
                height: 24,
                padding: const EdgeInsets.all(2),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: on
                        ? const [Color(0xFF34C77B), Color(0xFF0F8A45)]
                        : const [Color(0xFFF87171), Color(0xFFD92D2D)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 13, color: color),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate900,
                  ),
                ),
              ),
            ],
          ),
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
    _Tab(
      'Dashboard',
      Icons.home_outlined,
      Icons.home_outlined,
      AppRoutes.dashboard,
      color: AppColors.primary,
    ),
    _Tab(
      'Products',
      Icons.view_in_ar_outlined,
      Icons.view_in_ar_outlined,
      AppRoutes.products,
      color: Color(0xFF7C3AED),
    ),
    _Tab(
      'Inventory',
      Icons.move_to_inbox_outlined,
      Icons.move_to_inbox_outlined,
      AppRoutes.inventory,
      color: Color(0xFF16A34A),
    ),
    _Tab(
      'Orders',
      Icons.assignment_outlined,
      Icons.assignment_outlined,
      AppRoutes.orders,
      color: Color(0xFF9333EA),
      dot: true,
    ),
    _Tab(
      'Notifications',
      Icons.notifications_none,
      Icons.notifications_none,
      AppRoutes.notifications,
      color: Color(0xFFDB2777),
    ),
  ];

  /// A salesman's own bar: the pages of the web panel's salesman menu that the app has so far.
  static const _salesmanTabs = <_Tab>[
    _Tab(
      'Dashboard',
      Icons.home_outlined,
      Icons.home_outlined,
      AppRoutes.salesmanDashboard,
      color: AppColors.primary,
    ),
    _Tab(
      'Vendors',
      Icons.storefront_outlined,
      Icons.storefront_outlined,
      AppRoutes.salesmanVendors,
      color: Color(0xFF16A34A),
    ),
    _Tab(
      'Providers',
      Icons.handyman_outlined,
      Icons.handyman_outlined,
      AppRoutes.salesmanProviders,
      color: Color(0xFF9333EA),
    ),
    _Tab(
      'Documentation',
      Icons.menu_book_outlined,
      Icons.menu_book_outlined,
      AppRoutes.documentation,
      color: Color(0xFF2563EB),
    ),
  ];

  /// "More" menu groups, separated by dividers.
  static const List<List<String>> _moreGroups = [
    [AppRoutes.kpi, AppRoutes.attributes, AppRoutes.supplies],
    [AppRoutes.returns, AppRoutes.reviews, AppRoutes.wallet, AppRoutes.bank],
    [
      AppRoutes.settings,
      AppRoutes.support,
      AppRoutes.documentation,
      AppRoutes.subUsers,
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    // A staff login sees only the sections it was given.
    final session = _session;
    final tabs = _isSalesman ? _salesmanTabs : [for (final t in _tabs) if (menuShows(t.route, session)) t];
    final moreGroups = _isSalesman ? const <List<String>>[] : [
      for (final g in _moreGroups) [for (final r in g) if (menuShows(r, session)) r],
    ].where((g) => g.isNotEmpty).toList();

    VendorMenuItem byRoute(String r) =>
        vendorMenu.firstWhere((m) => m.route == r);

    final entries = <PopupMenuEntry<String>>[];
    for (var g = 0; g < moreGroups.length; g++) {
      if (g > 0) entries.add(const PopupMenuDivider(height: 8));
      for (final r in moreGroups[g]) {
        final m = byRoute(r);
        final active = currentRoute == r;
        entries.add(
          PopupMenuItem<String>(
            value: r,
            height: 44,
            child: Row(
              children: [
                IconTile(
                  icon: m.icon,
                  color: active ? AppColors.primary : m.color,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    m.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? AppColors.primary : AppColors.slate900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    if (entries.isNotEmpty) entries.add(const PopupMenuDivider(height: 8));
    entries.add(
      const PopupMenuItem<String>(
        value: AppRoutes.login,
        height: 44,
        child: Row(
          children: [
            IconTile(icon: Icons.logout, color: AppColors.danger, size: 32),
            SizedBox(width: 12),
            Text(
              'Logout',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
          ],
        ),
      ),
    );

    final count = tabs.length + 1; // up to 5 tabs + More
    var selected = tabs.indexWhere((t) => t.route == currentRoute);
    if (selected < 0)
      selected = currentRoute.isNotEmpty
          ? count - 1
          : -1; // a "More" page lights More

    Widget item(int i) {
      final active = selected == i;
      final more = i == count - 1;
      final tab = more ? null : tabs[i];
      Widget navItem(int unread) => _NavItem(
        label: more ? 'More' : tab!.label,
        icon: more ? Icons.more_horiz : (active ? tab!.activeIcon : tab!.icon),
        color: more ? AppColors.slate500 : tab!.color,
        active: active,
        dot: more ? false : tab!.dot,
        count: unread,
        onTap: more
            ? null
            : () {
                if (currentRoute != tab!.route) context.go(tab.route);
              },
      );
      final child = tab?.route == AppRoutes.notifications ? UnreadCount(builder: navItem) : navItem(0);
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
        boxShadow: [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(children: [for (var i = 0; i < count; i++) item(i)]),
    );
  }
}

class _Tab {
  const _Tab(
    this.label,
    this.icon,
    this.activeIcon,
    this.route, {
    required this.color,
    this.dot = false,
  });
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
    this.count = 0,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool active;
  final bool dot;

  /// A number on the icon, as on the web panel's bell; none when 0.
  final int count;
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
                if (count > 0)
                  Positioned(
                    left: 12,
                    top: -6,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      height: 16,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        count > 9 ? '9+' : '$count',
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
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
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
