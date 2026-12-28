import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/stock_limits.dart';

/// Colour for a stock level using the vendor's limits.
Color stockColor(int stock, StockLimits limits) {
  if (stock < limits.low) return AppColors.danger;
  if (stock <= limits.high) return AppColors.warning;
  return AppColors.success;
}

/// Small coloured dot shown before a product name.
class StockDot extends StatelessWidget {
  const StockDot({super.key, required this.color, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Square product image placeholder.
class ProductImagePlaceholder extends StatelessWidget {
  const ProductImagePlaceholder({super.key, this.size = 56, this.url});

  final double size;
  final String? url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.slateBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url!.isEmpty
          ? Icon(
              Icons.image_outlined,
              size: size * 0.45,
              color: const Color(0xFFCBD5E1),
            )
          : Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(
                Icons.image_outlined,
                size: size * 0.45,
                color: const Color(0xFFCBD5E1),
              ),
            ),
    );
  }
}
