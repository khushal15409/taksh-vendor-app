import 'package:flutter/material.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../orders/presentation/widgets/money.dart';
import '../../../orders/presentation/widgets/price_split.dart';
import '../../data/repositories/returns_repository.dart';
import '../../domain/entities/return_order.dart';

/// One return: its item, its money and where it has got to (web: returns/show).
class ReturnDetailPage extends StatefulWidget {
  const ReturnDetailPage({super.key, required this.returnId});
  final String returnId;

  @override
  State<ReturnDetailPage> createState() => _ReturnDetailPageState();
}

class _ReturnDetailPageState extends State<ReturnDetailPage> {
  ReturnDetail? _detail;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await sl<ReturnsRepository>().detail(widget.returnId);
    if (!mounted) return;
    setState(
      () => r.fold((f) => _error = f.message, (d) {
        _detail = d;
        _error = null;
      }),
    );
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final r = _detail;
    if (r == null) {
      return TkScaffold(
        title: 'Return',
        route: AppRoutes.returns,
        isRoot: false,
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator(color: AppColors.primary)
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.slate500),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: _retry, child: const Text('Try again')),
                    ],
                  ),
                ),
        ),
      );
    }
    final item = r.summary;
    final price = r.price;
    final tone = r.arrived ? AppColors.success : AppColors.info;
    return TkScaffold(
      title: 'Return for order ${item.orderNumber}',
      route: AppRoutes.returns,
      isRoot: false,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Approved ${r.approvedAt}', style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: tone.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.arrived ? 'This return is back with you' : 'This return is on its way to you',
                    style: TextStyle(fontWeight: FontWeight.w700, color: tone),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.arrived
                        ? 'The item has reached you. Check it against the reason below.'
                        : 'Admin has approved it and the pickup is under way. Nothing for you to do until it arrives.',
                    style: const TextStyle(fontSize: 13, color: AppColors.slate700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const TkSectionTitle('The item'),
            TkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _field('Product', item.product, sub: r.options),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _field('SKU', r.sku)),
                      Expanded(child: _field('Quantity', item.qtyText)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Why it came back', item.reason.isEmpty ? 'No reason given' : item.reason),
                  if (r.qcStatus != null) ...[
                    const SizedBox(height: 12),
                    _field(
                      'Checked on arrival',
                      '${_capital(r.qcStatus!)}${(r.qcNotes ?? '').isEmpty ? '' : ' - ${r.qcNotes}'}',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const TkSectionTitle('Money on this return'),
            TkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (price == null)
                    const Text(
                      'The order line for this return is no longer available, so the amounts cannot be shown.',
                      style: TextStyle(fontSize: 13, color: AppColors.slate500),
                    )
                  else ...[
                    const Text(
                      'ORDER ITEM PRICE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.slate500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    PriceSplit(
                      youGet: price.youGet,
                      selling: price.selling,
                      charge: price.charge,
                      customer: price.customer,
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Return charge',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700),
                          ),
                        ),
                        Text(
                          item.charge > 0 ? '-${rupees(item.charge)}' : '-',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFFDC2626)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const TkSectionTitle('Progress'),
            TkCard(child: _Progress(steps: r.steps)),
          ],
        ),
      ),
    );
  }

  static String _capital(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  static Widget _field(String label, String value, {String sub = ''}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: AppColors.slate500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900),
        ),
        if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.steps});
  final List<ReturnStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: steps[i].at != null ? AppColors.success : Colors.white,
                      border: Border.all(color: steps[i].at != null ? AppColors.success : AppColors.border, width: 2),
                    ),
                  ),
                  if (i != steps.length - 1) Container(width: 2, height: 34, color: AppColors.borderSoft),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      steps[i].label,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900),
                    ),
                    Text(steps[i].at ?? 'Not yet', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
