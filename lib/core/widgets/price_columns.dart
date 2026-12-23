import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Selling Price | Taksh Charge | Customer Pays, side by side. Amounts come already formatted.
class PriceColumns extends StatelessWidget {
  const PriceColumns({super.key, required this.selling, required this.charge, required this.customerPays});

  final String selling;
  final String charge;
  final String customerPays;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Row(
        children: [
          Expanded(child: _column('Selling Price', selling, AppColors.slate500, AppColors.slate900)),
          _divider(),
          Expanded(child: _column('Taksh Charge', charge, AppColors.slate500, AppColors.slate900)),
          _divider(),
          Expanded(child: _column('Customer Pays', customerPays, AppColors.successDeep, AppColors.successDeep)),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 34, color: const Color(0xFFE2E8F0));

  Widget _column(String label, String value, Color labelColor, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: TextStyle(fontSize: 11.5, color: labelColor)),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: valueColor)),
          ),
        ],
      ),
    );
  }
}
