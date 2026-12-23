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
import '../widgets/price_breakup.dart' show PriceBreakupData, rupee;

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  late List<Product> _products;
  final Map<String, bool> _onSale = {};
  int _tab = 0; // 0 all, 1 pending, 2 approved, 3 rejected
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
      _tab == 1 ? ProductStatus.pending : (_tab == 2 ? ProductStatus.active : ProductStatus.rejected);

  List<Product> get _tabItems => _tab == 0 ? List<Product>.of(_products) : _products.where((p) => p.status == _status).toList();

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
      actions: [_addButton()],
      body: Column(
        children: [
          // Sticky part: status tabs, search and the filter row stay while the products scroll.
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                StatusPillGrid(
                  columns: 4,
                  labels: const ['All', 'Pending', 'Approved', 'Rejected'],
                  icons: const [Icons.apps, Icons.access_time, Icons.check_circle_outline, Icons.cancel_outlined],
                  counts: [
                    _products.length,
                    _countStatus(ProductStatus.pending),
                    _countStatus(ProductStatus.active),
                    _countStatus(ProductStatus.rejected),
                  ],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: 10),
                StatusPillGrid(
                  columns: 3,
                  labels: const ['All', 'Standard', '30 min'],
                  icons: const [Icons.apps, Icons.view_in_ar_outlined, Icons.bolt],
                  counts: [
                    tabItems.length,
                    tabItems.where((p) => !p.isQuick).length,
                    tabItems.where((p) => p.isQuick).length,
                  ],
                  selected: _kind,
                  onChanged: (i) => setState(() => _kind = i),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 12, offset: Offset(0, 4))],
                        ),
                        child: TextField(
                          onChanged: (v) => setState(() => _search = v),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            hintText: 'Search by name or SKU',
                            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                            prefixIcon: const Icon(Icons.search, size: 22, color: AppColors.slate500),
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: AppColors.line)),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: AppColors.line)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: AppColors.primary)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _stockButton(),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 90),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                  child: Row(
                    children: [
                      Container(width: 4, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
                      const SizedBox(width: 8),
                      Text(
                        '${const ['All Products', 'Pending Products', 'Approved Products', 'Rejected Products'][_tab]} (${items.length})',
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.slate900),
                      ),
                    ],
                  ),
                ),
                if (items.isEmpty)
                  Padding(
                    padding: _hp,
                    child: TkEmptyState(
                      message: _search.trim().isNotEmpty
                          ? 'No products found'
                          : (_tab == 0
                              ? 'No products yet'
                              : (_tab == 1
                                  ? 'No products pending approval'
                                  : (_tab == 2 ? 'No approved products yet' : 'No rejected products'))),
                      icon: Icons.inventory_2_outlined,
                    ),
                  )
                else ...[
                  for (final p in items) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: _card(p)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Round button with the red / amber / green dots; opens the stock colour limits.
  Widget _stockButton() {
    return Tooltip(
      message: 'Stock colours',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _openStockLimits,
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBBF7D0)),
            boxShadow: const [BoxShadow(color: Color(0x120F172A), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StockDot(color: AppColors.danger, size: 6),
              SizedBox(width: 2),
              StockDot(color: AppColors.warning, size: 6),
              SizedBox(width: 2),
              StockDot(color: AppColors.success, size: 6),
            ],
          ),
        ),
      ),
    );
  }

  /// Round orange "+" button in the header, next to the title: opens Add Product.
  Widget _addButton() {
    return Tooltip(
      message: 'Add Product',
      child: Material(
        shape: const CircleBorder(),
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push(AppRoutes.productAdd),
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFB63D), AppColors.primary],
              ),
              boxShadow: [BoxShadow(color: Color(0x40F49A00), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: const Icon(Icons.add, size: 24, color: Colors.white),
          ),
        ),
      ),
    );
  }

  /// Product card, same family as the dashboard's order card: photo, name and status, the green
  /// "You get" strip, the three prices, MRP / stock, and the View / Edit / Delete buttons.
  Widget _card(Product p) {
    final on = _onSale[p.id] ?? true;
    final hidden = p.status == ProductStatus.active && !on;
    final dot = stockColor(p.lowestStock, _limits);
    final gst = double.tryParse(p.gstSlab.replaceAll('%', '')) ?? 0;
    final split = PriceBreakupData(mrp: p.minSelling, gstPercent: gst);
    final chipColor = p.isQuick ? const Color(0xFFC2410C) : const Color(0xFF5B21B6);
    const green = AppColors.successDeep;

    Widget price(String label, String value, Color color) => Expanded(
          child: Column(
            children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.slate500)),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
              ),
            ],
          ),
        );

    return Opacity(
      opacity: hidden ? 0.7 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEDF2F7)),
          boxShadow: const [BoxShadow(color: Color(0x140F172A), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push(AppRoutes.productDetailOf(p.id)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ProductImagePlaceholder(size: 72),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    p.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.slate900),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _statusWidget(p, on),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: chipColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(p.isQuick ? Icons.bolt : Icons.view_in_ar_outlined, size: 13, color: chipColor),
                                      const SizedBox(width: 4),
                                      Text(p.isQuick ? '30 min' : 'Standard',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: chipColor)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StockDot(color: dot),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                children: [
                                  const Icon(Icons.account_balance_wallet_outlined, size: 17, color: green),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text('You get ${rupee(split.youGet)}',
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: green)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        price('Selling Price', rupee(p.minSelling), AppColors.slate900),
                        const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
                        price('Taksh Charge', rupee(PriceBreakupData.takshCharge), AppColors.slate900),
                        const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
                        price('Customer Pays', rupee(split.customerPays), green),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: Color(0xFFEDF2F7)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text.rich(TextSpan(
                        style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
                        children: [
                          const TextSpan(text: 'MRP: '),
                          TextSpan(text: rupee(p.minMrp), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.slate900)),
                        ],
                      )),
                      const Spacer(),
                      Text.rich(TextSpan(
                        style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
                        children: [
                          const TextSpan(text: 'Stock: '),
                          TextSpan(
                              text: p.totalStock > 0 ? '${p.totalStock} units' : 'Out of stock',
                              style: TextStyle(fontWeight: FontWeight.w800, color: dot)),
                        ],
                      )),
                    ],
                  ),
                  if (p.status == ProductStatus.rejected && p.rejectReason != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _showReason(p),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.info_outline, size: 16, color: AppColors.danger),
                          SizedBox(width: 6),
                          Text('View Reason',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.danger)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _actionBtn(Icons.visibility_outlined, 'View', AppColors.slate700, AppColors.line,
                            () => context.push(AppRoutes.productDetailOf(p.id))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionBtn(Icons.edit_outlined, 'Edit', AppColors.primaryDark, AppColors.primary,
                            () => context.push(AppRoutes.productEditOf(p.id))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionBtn(Icons.delete_outline, 'Delete', AppColors.danger, const Color(0xFFFCA5A5),
                            () => _confirmDelete(p)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, Color border, VoidCallback onTap) {
    final shape = StadiumBorder(side: BorderSide(color: border, width: 1.2));
    return Material(
      color: Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 5),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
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
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: on ? AppColors.successDeep : AppColors.slate500),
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
