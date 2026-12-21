import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';

/// Static (mock) settlement maths, mirroring the web "Settlement breakdown".
class PriceBreakupData {
  PriceBreakupData({required double mrp, required double gstPercent}) {
    customerPays = mrp + takshCharge;
    final base = gstPercent > 0 ? mrp / (1 + gstPercent / 100) : mrp;
    vendorGst = mrp - base;
    commission = base * commissionPc / 100;
    tcs = base * tcsPc / 100;
    tds = base * tdsPc / 100;
    gateway = customerPays * gatewayPc / 100;
    gatewayGst = gateway * 0.18;
    youGet = mrp - commission - vendorGst - tcs - tds - gateway - gatewayGst;
    this.mrp = mrp;
  }

  static const double takshCharge = 10;
  static const double commissionPc = 5;
  static const double tcsPc = 1;
  static const double tdsPc = 0.1;
  static const double gatewayPc = 2;

  late final double mrp;
  late final double customerPays;
  late final double vendorGst;
  late final double commission;
  late final double tcs;
  late final double tds;
  late final double gateway;
  late final double gatewayGst;
  late final double youGet;
}

String rupee(double v) {
  final neg = v < 0;
  var s = v.abs().toStringAsFixed(2);
  if (s.endsWith('.00')) s = s.substring(0, s.length - 3);
  return '${neg ? '-' : ''}\u20B9$s';
}

/// "Settlement breakdown" card: what the customer pays and what the vendor gets.
class PriceBreakupCard extends StatelessWidget {
  const PriceBreakupCard({super.key, required this.mrp, required this.gstPercent, this.title = 'Settlement breakdown'});

  final double mrp;
  final double gstPercent;
  final String title;

  @override
  Widget build(BuildContext context) {
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
          const Text(
            'What the vendor gets and what the customer pays',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          if (mrp <= 0)
            const Text('Enter an MRP to see the breakup.', style: TextStyle(fontSize: 13, color: AppColors.textMuted))
          else
            _lines(PriceBreakupData(mrp: mrp, gstPercent: gstPercent)),
        ],
      ),
    );
  }

  Widget _lines(PriceBreakupData b) {
    return Column(
      children: [
        _line('MRP', rupee(b.mrp)),
        _line('Taksh charge (incl. GST)', '+${rupee(PriceBreakupData.takshCharge)}'),
        _line('Customer pays', rupee(b.customerPays), bold: true),
        const Divider(height: 20),
        _line('Commission fee (${PriceBreakupData.commissionPc.toStringAsFixed(0)}%)', '-${rupee(b.commission)}', cut: true),
        _line('GST (${gstPercent.toStringAsFixed(0)}%)', '-${rupee(b.vendorGst)}', cut: true),
        _line('TCS (${PriceBreakupData.tcsPc.toStringAsFixed(0)}%)', '-${rupee(b.tcs)}', cut: true),
        _line('TDS (${PriceBreakupData.tdsPc}%)', '-${rupee(b.tds)}', cut: true),
        _line('Gateway charge (${PriceBreakupData.gatewayPc.toStringAsFixed(0)}%)', '-${rupee(b.gateway)}', cut: true),
        _line('GST on that charge', '-${rupee(b.gatewayGst)}', cut: true),
        const Divider(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('You get', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
              Text(
                rupee(b.youGet),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.success),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Settlement can change with the quantity in the order and the charge that applies on the day of the order.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _line(String label, String value, {bool cut = false, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.slate500,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: cut ? AppColors.danger : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
