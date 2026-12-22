import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/product_mock.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/stock_limits.dart';
import '../../../dashboard/presentation/widgets/order_status_grid.dart';
import '../widgets/stock_dot.dart';
import '../widgets/price_breakup.dart' show rupee;

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  late List<Product> _products;
  final Map<String, bool> _onSale = {};
  int _tab = 0; // 0 pending, 1 active, 2 rejected
  int _kind = 0; // 0 all, 1 standard, 2 quick
  String _search = '';
  StockLimits _limits = const StockLimits();

  @override
  void initState() {
    super.initState();
    _products = List<Product>.of(mockProducts);
    for (final p in _products) {
      _onSale[p.id] = p.onSale;
    }
  }

  static const EdgeInsets _hp = EdgeInsets.symmetric(horizontal: 16);

  ProductStatus get _status =>
      _tab == 0 ? ProductStatus.pending : (_tab == 1 ? ProductStatus.active : ProductStatus.rejected);

  List<Product> get _tabItems => _products.where((p) => p.status == _status).toList();

  List<Product> get _visible {
    final q = _search.trim().toLowerCase();
    return _tabItems.where((p) {
      if (_kind == 1 && p.isQuick) return false;
      if (_kind == 2 && !p.isQuick) return false;
      if (q.isEmpty) return true;
      if (p.name.toLowerCase().contains(q)) return true;
      for (final v in p.variants) {
        if (v.sku.toLowerCase().contains(q)) return true;
      }
      return false;
    }).toList();
  }

  int _countStatus(ProductStatus s) => _products.where((p) => p.status == s).length;

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    final tabItems = _tabItems;
    return TkScaffold(
      title: 'Products Management',
      route: AppRoutes.products,
      isRoot: true,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.productAdd),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: Column(
        children: [
          // Sticky part: status tabs, search and the filter row stay while the products scroll.
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                OrderStatusGrid(
                  labels: const ['Pending Approval', 'Approved', 'Rejected'],
                  counts: [
                    _countStatus(ProductStatus.pending),
                    _countStatus(ProductStatus.active),
                    _countStatus(ProductStatus.rejected),
                  ],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                  icons: const [Icons.hourglass_top_rounded, Icons.check_circle_outline, Icons.cancel_outlined],
                  colors: const [AppColors.warning, AppColors.success, AppColors.danger],
                ),
                const SizedBox(height: 10),
                TkSearchField(
                  hint: 'Search products by name or SKU...',
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _stockButton(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _kindSwitch(
                        ['All', 'Standard', '30 min'],
                        [
                          tabItems.length,
                          tabItems.where((p) => !p.isQuick).length,
                          tabItems.where((p) => p.isQuick).length,
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 90),
              children: [
                if (items.isEmpty)
                  Padding(
                    padding: _hp,
                    child: TkEmptyState(
                      message: _search.trim().isNotEmpty
                          ? 'No products found'
                          : (_tab == 0
                              ? 'No products pending approval'
                              : (_tab == 1 ? 'No approved products yet' : 'No rejected products')),
                      icon: Icons.inventory_2_outlined,
                    ),
                  )
                else ...[
                  for (final p in items) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: _card(p)),
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        "You've reached the end of the list",
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF94A3B8)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Compact "Stock" button (red / amber / green dots) that opens the stock colour limits.
  Widget _stockButton() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _openStockLimits,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StockDot(color: AppColors.danger, size: 8),
              SizedBox(width: 3),
              StockDot(color: AppColors.warning, size: 8),
              SizedBox(width: 3),
              StockDot(color: AppColors.success, size: 8),
              SizedBox(width: 8),
              Text('Stock', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.slate700)),
            ],
          ),
        ),
      ),
    );
  }

  /// All / Standard / 30 min as one segmented control, so it fits beside the Stock button.
  Widget _kindSwitch(List<String> labels, List<int> counts) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _kind = i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _kind == i ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${labels[i]} ${counts[i]}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kind == i ? Colors.white : AppColors.slate700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(Product p) {
    final on = _onSale[p.id] ?? true;
    final hidden = p.status == ProductStatus.active && !on;
    final dot = stockColor(p.lowestStock, _limits);
    final stockText = p.totalStock > 0 ? '${p.totalStock} units' : 'Out of stock';
    final quickColor = p.isQuick ? AppColors.primaryDark : AppColors.slate500;
    return Opacity(
      opacity: hidden ? 0.7 : 1,
      child: AccentCard(
        accent: p.status == ProductStatus.active
            ? AppColors.success
            : (p.status == ProductStatus.pending ? AppColors.warning : AppColors.danger),
        padding: const EdgeInsets.all(14),
        onTap: () => context.push(AppRoutes.productDetailOf(p.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ProductImagePlaceholder(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.slate900),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _pill(p.isQuick ? Icons.bolt : Icons.local_shipping_outlined,
                              p.isQuick ? '30 min' : 'Standard', quickColor,
                              p.isQuick ? const Color(0xFFFFF7E6) : const Color(0xFFF1F5F9)),
                          _pill(Icons.circle, stockText, dot, dot.withValues(alpha: 0.10), iconSize: 8),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _statusWidget(p, on),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.slateBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderHeader),
              ),
              child: Row(
                children: [
                  Text(
                    rupee(p.minSelling),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900),
                  ),
                  if (p.minSelling < p.minMrp) ...[
                    const SizedBox(width: 8),
                    Text(
                      rupee(p.minMrp),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                  const Spacer(),
                  const Text('Starting price', style: TextStyle(fontSize: 11.5, color: AppColors.slate500)),
                ],
              ),
            ),
            if (p.status == ProductStatus.rejected && p.rejectReason != null) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () => _showReason(p),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: AppColors.danger),
                    SizedBox(width: 6),
                    Text(
                      'View Reason',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.danger),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _actionBtn('View', Icons.visibility_outlined, AppColors.slate700,
                      () => context.push(AppRoutes.productDetailOf(p.id))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionBtn('Edit', Icons.edit_outlined, AppColors.slate700,
                      () => context.push(AppRoutes.productEditOf(p.id))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionBtn('Delete', Icons.delete_outline, const Color(0xFFDC2626), () => _confirmDelete(p)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String text, Color fg, Color bg, {double iconSize = 13}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 5),
          Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg)),
        ],
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: color == AppColors.slate700 ? AppColors.line : color.withValues(alpha: 0.4)),
    );
    return Material(
      color: Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusWidget(Product p, bool on) {
    switch (p.status) {
      case ProductStatus.active:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              on ? 'On sale' : 'Hidden',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate700),
            ),
            const SizedBox(width: 4),
            SizedBox(
              height: 24,
              child: FittedBox(
                child: Switch(
                  value: on,
                  activeColor: AppColors.success,
                  onChanged: (v) => setState(() => _onSale[p.id] = v),
                ),
              ),
            ),
          ],
        );
      case ProductStatus.rejected:
        return const TkBadge('Rejected', color: AppColors.danger);
      case ProductStatus.pending:
        return const TkBadge('Pending', color: AppColors.warning);
    }
  }

  void _showReason(Product p) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.danger),
            SizedBox(width: 8),
            Expanded(child: Text('Product Rejection Reason', style: TextStyle(fontSize: 17))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Product: ${p.name}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rejection Reason:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF991B1B)),
                  ),
                  const SizedBox(height: 4),
                  Text(p.rejectReason ?? '', style: const TextStyle(fontSize: 13, color: Color(0xFFB91C1C))),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  void _confirmDelete(Product p) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product'),
        content: Text('Delete "${p.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() => _products.removeWhere((x) => x.id == p.id));
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }

  void _openStockLimits() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _StockLimitsSheet(
        initial: _limits,
        onSaved: (l) => setState(() => _limits = l),
      ),
    );
  }
}

class _StockLimitsSheet extends StatefulWidget {
  const _StockLimitsSheet({required this.initial, required this.onSaved});

  final StockLimits initial;
  final ValueChanged<StockLimits> onSaved;

  @override
  State<_StockLimitsSheet> createState() => _StockLimitsSheetState();
}

class _StockLimitsSheetState extends State<_StockLimitsSheet> {
  late final TextEditingController _low;
  late final TextEditingController _high;
  String? _error;

  @override
  void initState() {
    super.initState();
    _low = TextEditingController(text: '${widget.initial.low}');
    _high = TextEditingController(text: '${widget.initial.high}');
    _low.addListener(_refresh);
    _high.addListener(_refresh);
  }

  @override
  void dispose() {
    _low.dispose();
    _high.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  int? get _lowV => int.tryParse(_low.text.trim());
  int? get _highV => int.tryParse(_high.text.trim());

  void _save() {
    final l = _lowV;
    final h = _highV;
    if (l == null || h == null || l < 1 || h < 1 || l > 100000 || h > 100000) {
      setState(() => _error = 'Enter whole numbers between 1 and 100000.');
      return;
    }
    if (h < l) {
      setState(() => _error = 'Green above must not be lower than Red below.');
      return;
    }
    widget.onSaved(StockLimits(low: l, high: h));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final lowText = _lowV?.toString() ?? '-';
    final highText = _highV?.toString() ?? '-';
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Stock colours', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
            ],
          ),
          const Text(
            'Each product takes the colour of its lowest variant stock. Only your shop uses these numbers.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TkTextField(
                  label: 'Red below',
                  controller: _low,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TkTextField(
                  label: 'Green above',
                  controller: _high,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _key(AppColors.danger, 'Below $lowText left'),
          _key(AppColors.warning, '$lowText to $highText left'),
          _key(AppColors.success, 'More than $highText left'),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(fontSize: 12, color: AppColors.danger)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: TkButton('Cancel', outlined: true, onPressed: () => Navigator.of(context).pop())),
              const SizedBox(width: 12),
              Expanded(child: TkButton('Save', onPressed: _save)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _key(Color c, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          StockDot(color: c),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(fontSize: 13, color: AppColors.slate700)),
        ],
      ),
    );
  }
}
