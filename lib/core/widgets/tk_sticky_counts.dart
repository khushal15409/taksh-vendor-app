import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'tk_list_break.dart';

/// A screen's count buttons with the partition strip under them. The small arrow on the right of the
/// strip hides or shows the buttons; it sits on the strip, so it never covers a count.
///
/// Shown by default. The choice is kept per [name] until the app is closed.
/// Put it above the scrolling part of a Column, or use [TkStickyCountsList] / [tkStickySection].
class TkStickyCounts extends StatefulWidget {
  const TkStickyCounts({super.key, required this.name, required this.child, this.label = 'counts'});

  final String name;

  /// The count buttons, with their own side padding.
  final Widget child;

  /// Used in the arrow's tooltip: "Hide counts" / "Show counts".
  final String label;

  static final Set<String> _hidden = <String>{};

  @override
  State<TkStickyCounts> createState() => _TkStickyCountsState();
}

class _TkStickyCountsState extends State<TkStickyCounts> with WidgetsBindingObserver {
  bool _keyboard = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboard = View.of(context).viewInsets.bottom > 0;
  }

  /// While the keyboard is open there is little room, so the counts step aside for the list.
  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final open = View.of(context).viewInsets.bottom > 0;
    if (open != _keyboard) setState(() => _keyboard = open);
  }

  void _toggle() {
    if (_keyboard) {
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() => TkStickyCounts._hidden.remove(widget.name));
      return;
    }
    setState(() {
      if (!TkStickyCounts._hidden.remove(widget.name)) TkStickyCounts._hidden.add(widget.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    final open = !_keyboard && !TkStickyCounts._hidden.contains(widget.name);
    final tip = '${open ? 'Hide' : 'Show'} ${widget.label}';
    return Material(
      color: AppColors.background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: open ? SizedBox(width: double.infinity, child: widget.child) : const SizedBox(width: double.infinity),
          ),
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              const TkListBreak(),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Semantics(
                  button: true,
                  expanded: open,
                  child: Tooltip(
                    message: tip,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _toggle,
                      child: SizedBox(
                        width: 56,
                        height: 32,
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 22,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                size: 20, color: AppColors.primaryDark),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The slivers of one sticky section: [counts] stay at the top while [children] scroll under them.
/// On a page with several sections, wrap all but the last in a SliverMainAxisGroup, so each one is
/// pushed away by the next instead of piling up.
List<Widget> tkStickySection({
  required String name,
  required Widget counts,
  required List<Widget> children,
  EdgeInsets padding = EdgeInsets.zero,
}) {
  return [
    PinnedHeaderSliver(child: TkStickyCounts(name: name, child: counts)),
    SliverPadding(padding: padding, sliver: SliverList.list(children: children)),
  ];
}

/// A scrolling page whose count buttons stay at the top. [before] scrolls away first.
class TkStickyCountsList extends StatelessWidget {
  const TkStickyCountsList({
    super.key,
    required this.name,
    required this.counts,
    required this.children,
    this.before = const [],
    this.padding = EdgeInsets.zero,
    this.controller,
  });

  final String name;
  final Widget counts;
  final List<Widget> before;
  final List<Widget> children;
  final EdgeInsets padding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        if (before.isNotEmpty) SliverList.list(children: before),
        ...tkStickySection(name: name, counts: counts, children: children, padding: padding),
      ],
    );
  }
}
