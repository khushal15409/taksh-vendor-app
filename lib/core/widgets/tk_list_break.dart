import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Blue sheet handle between a screen's pinned counts and its search + list.
class TkListBreak extends StatelessWidget {
  const TkListBreak({
    super.key,
    required this.expanded,
    required this.onToggle,
    required this.tooltip,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final String tooltip;

  static const double _height = 20;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: SizedBox(
        width: double.infinity,
        height: _height + 8,
        child: OverflowBox(
          maxWidth: width,
          minWidth: width,
          child: Container(
            height: _height + 8,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE5F5FC), Colors.white],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x12075A9B),
                  blurRadius: 10,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: Tooltip(
              message: tooltip,
              child: Semantics(
                button: true,
                expanded: expanded,
                label: tooltip,
                child: InkWell(
                  onTap: onToggle,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    width: 48,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Icon(
                      expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 21,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
