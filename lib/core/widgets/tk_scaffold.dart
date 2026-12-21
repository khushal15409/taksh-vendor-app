import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../routing/app_routes.dart';
import '../theme/app_colors.dart';
import 'app_drawer.dart';

/// Page frame used by every screen inside the vendor panel.
/// Header = the web panel header: menu button, title, Standard / 30 min
/// catalogue switches, notification bell and the vendor avatar.
///
/// - [route]: this page's `AppRoutes` path (highlights the drawer item).
/// - [isRoot]: true for drawer pages (shows the menu button), false for
///   detail/form pages (shows a back button and no drawer).
class TkScaffold extends StatelessWidget {
  const TkScaffold({
    super.key,
    required this.title,
    required this.body,
    this.route = '',
    this.isRoot = true,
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
    return Scaffold(
      backgroundColor: backgroundColor,
      drawer: isRoot ? AppDrawer(currentRoute: route) : null,
      appBar: AppBar(
        title: Text(title),
        shape: const Border(bottom: BorderSide(color: AppColors.borderHeader)),
        leading: isRoot
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.dashboard),
              ),
        actions: [
          ...actions,
          if (isRoot) ...[
            const _BellButton(),
            const Padding(
              padding: EdgeInsets.only(right: 12, left: 4),
              child: CircleAvatar(
                radius: 17,
                backgroundImage: AssetImage('assets/images/avatar_placeholder.png'),
              ),
            ),
          ],
        ],
        bottom: bottom,
      ),
      body: Column(
        children: [
          if (showCatalogueSwitches) const CatalogueSwitchesBar(),
          Expanded(child: body),
        ],
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.borderSoft),
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.notifications_none, size: 20, color: AppColors.slate700),
            onPressed: () => context.push(AppRoutes.notifications),
          ),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: Container(
            constraints: const BoxConstraints(minWidth: 16),
            height: 16,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

/// "Standard" and "30 min" catalogue pill switches from the web header.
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
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          Expanded(child: _pill('Standard', standard, (v) => setState(() => standard = v))),
          const SizedBox(width: 10),
          Expanded(child: _pill('30 min', quick, (v) => setState(() => quick = v))),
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
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: AppColors.borderSoft),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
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
            const SizedBox(width: 8),
            Text(
              '$label ${on ? 'On' : 'Off'}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
