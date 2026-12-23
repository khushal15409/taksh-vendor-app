import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small drawn shop (striped awning, window, door, plant) used on the welcome banner.
class ShopArt extends StatelessWidget {
  const ShopArt({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) {
    final w = size * 1.25;
    return SizedBox(
      width: w,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // shop body
          Positioned(
            left: w * 0.08,
            right: w * 0.2,
            bottom: 0,
            height: size * 0.62,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1DC),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(6)),
                border: Border.all(color: const Color(0xFFF7D9A8)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      margin: EdgeInsets.only(top: size * 0.12, bottom: size * 0.1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD8EEFB),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFB7DDF3)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: size * 0.26,
                    margin: EdgeInsets.only(top: size * 0.1, right: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // awning
          Positioned(
            left: 0,
            right: w * 0.12,
            top: size * 0.1,
            height: size * 0.34,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(10)),
              child: Row(
                children: [
                  for (var i = 0; i < 6; i++)
                    Expanded(child: Container(color: i.isEven ? AppColors.primary : Colors.white)),
                ],
              ),
            ),
          ),
          // plant
          Positioned(
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.eco, size: size * 0.38, color: const Color(0xFF16A34A)),
                Container(
                  width: size * 0.2,
                  height: size * 0.16,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD97706),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(4)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
