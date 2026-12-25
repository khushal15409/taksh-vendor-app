import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Partition between a screen's count buttons and its search + list: the top of a rounded sheet with
/// a soft orange glow and a small handle. It reaches both screen edges even inside a padded parent.
class TkListBreak extends StatelessWidget {
  const TkListBreak({super.key});

  static const double _height = 20;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: SizedBox(
        width: double.infinity,
        height: _height,
        child: OverflowBox(
          maxWidth: width,
          minWidth: width,
          child: Container(
            height: _height,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 7),
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE5F5FC), Colors.white],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x2EF49A00),
                  blurRadius: 10,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
