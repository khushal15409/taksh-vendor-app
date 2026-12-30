import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'money.dart';

/// "You get" first, then how the customer's price is made up
/// (web: components/price-split.blade.php).
class PriceSplit extends StatelessWidget {
  const PriceSplit({
    super.key,
    required this.youGet,
    required this.selling,
    required this.charge,
    this.customer,
  });

  final double youGet;
  final double selling;
  final double charge;

  /// What the customer paid, when the server says it; otherwise selling + charge.
  final double? customer;

  @override
  Widget build(BuildContext context) {
    const strong = TextStyle(color: AppColors.slate700);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'You get ${rupees(youGet)}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
        ),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.slate500),
            children: [
              const TextSpan(text: 'Selling price '),
              TextSpan(text: rupees(selling), style: strong),
              const TextSpan(text: ' + Taksh charge '),
              TextSpan(text: rupees(charge), style: strong),
              const TextSpan(text: ' = Customer pays '),
              TextSpan(
                text: rupees(customer ?? selling + charge),
                style: const TextStyle(color: AppColors.slate700, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
