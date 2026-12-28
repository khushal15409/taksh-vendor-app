import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/stock_limits.dart';
import '../../data/repositories/product_repository.dart';
import '../widgets/stock_dot.dart';
import '../widgets/price_breakup.dart' show PriceBreakupData, rupee;

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  List<Product> _products = [];
  bool _loading = true;
  String? _loadError;
  final Map<String, bool> _onSale = {};
  int _tab = 0; // 0 all, 1 pending, 2 approved, 3 rejected
  bool _grid = false;
  int _stock = 0; // 0 all, 1 low, 2 out of stock
  int _kind = 0; // 0 all, 1 standard, 2 quick
  String _search = '';
  StockLimits _limits = const StockLimits();

  ProductRepository get _repository => sl<ProductRepository>();

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final products = await _repository.list();
      if (!mounted) return;
      setState(() {
        _products = products;
        _onSale
          ..clear()
          ..addEntries(products.map((p) => MapEntry(p.id, p.onSale)));
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = '$error';
        _loading = false;
      });
    }
  }

  static const EdgeInsets _hp = EdgeInsets.symmetric(horizontal: 16);

  static const List<ProductStatus> _statuses = [
    ProductStatus.pending,
    ProductStatus.active,
    ProductStatus.rejected,
  ];

  List<Product> get _tabItems => _tab == 0
      ? _products
      : _products.where((p) => p.status == _statuses[_tab - 1]).toList();

  List<Product> get _visible {
    final q = _search.trim().toLowerCase();
    return _tabItems.where((p) {
      if (_kind == 1 && p.isQuick) return false;
      if (_kind == 2 && !p.isQuick) return false;
      if (_stock == 1 && (p.totalStock <= 0 || p.lowestStock >= _limits.low))
        return false;
      if (_stock == 2 && p.totalStock > 0) return false;
      if (q.isEmpty) return true;
      if (p.name.toLowerCase().contains(q)) return true;
      for (final v in p.variants) {
        if (v.sku.toLowerCase().contains(q)) return true;
      }
      return false;
    }).toList();
  }

  int _countStatus(ProductStatus s) =>
      _products.where((p) => p.status == s).length;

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
            child: Column(
              children: [
                TkStickyCounts(
                  name: 'products',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: StatusPillGrid(
                      labels: const [
                        'All Products',
                        'Pending',
                        'Approved',
                        'Rejected',
                        'Standard',
                        '30 min',
                      ],
                      icons: const [
                        Icons.inventory_2_outlined,
                        Icons.access_time,
                        Icons.check_circle_outline,
                        Icons.cancel_outlined,
                        Icons.view_in_ar_outlined,
                        Icons.bolt,
                      ],
                      colors: const [
                        Color(0xFFF97316),
                        Color(0xFFD97706),
                        Color(0xFF16A34A),
                        Color(0xFFDC2626),
                        Color(0xFF9333EA),
                        Color(0xFF2563EB),
                      ],
                      counts: [
                        _products.length,
                        _countStatus(ProductStatus.pending),
                        _countStatus(ProductStatus.active),
                        _countStatus(ProductStatus.rejected),
                        tabItems.where((p) => !p.isQuick).length,
                        tabItems.where((p) => p.isQuick).length,
                      ],
                      // First four pick the status; Standard / 30 min narrow it further (tap again to undo).
                      selected: _tab,
                      alsoSelected: _kind == 0 ? -1 : 3 + _kind,
                      onChanged: (i) => setState(() {
                        if (i == 0) {
                          _tab = 0;
                          _kind = 0;
                        } else if (i < 4) {
                          _tab = i;
                        } else {
                          _kind = _kind == i - 3 ? 0 : i - 3;
                        }
                      }),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TkSearchBar(
                    hint: 'Search name or SKU',
                    onChanged: (v) => setState(() => _search = v),
                    filterActive: _stock != 0,
                    onFilter: _openFilter,
                    gridView: _grid,
                    onToggleView: () => setState(() => _grid = !_grid),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 90),
              children: [
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 60),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_loadError != null && _products.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
                    child: Column(
                      children: [
                        Text(
                          _loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.slate500),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _loadProducts,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  )
                else if (items.isEmpty)
                  Padding(
                    padding: _hp,
                    child: TkEmptyState(
                      message: _search.trim().isNotEmpty
                          ? 'No products found'
                          : 'No products here',
                      icon: Icons.inventory_2_outlined,
                    ),
                  )
                else if (_grid)
                  for (var i = 0; i < items.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _gridCard(items[i])),
                          const SizedBox(width: 8),
                          Expanded(
                            child: i + 1 < items.length
                                ? _gridCard(items[i + 1])
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    )
                else
                  for (final p in items)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: _card(p),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilter() async {
    final i = await showTkFilterSheet(
      context,
      title: 'Filter products',
      options: const [
        'All stock',
        'Low stock',
        'Out of stock',
        'Stock colour limits',
      ],
      selected: _stock,
    );
    if (i == null || !mounted) return;
    if (i == 3) {
      _openStockLimits();
    } else {
      setState(() => _stock = i);
    }
  }

  /// Small card for the grid view; opens the product.
  Widget _gridCard(Product p) {
    final gst = double.tryParse(p.gstSlab.replaceAll('%', '')) ?? 0;
    final split = PriceBreakupData(mrp: p.minSelling, gstPercent: gst);
    return TkCard(
      padding: const EdgeInsets.all(10),
      onTap: () => _open(AppRoutes.productDetailOf(p.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProductImagePlaceholder(size: 44, url: p.imageUrl),
              const Spacer(),
              StockDot(color: stockColor(p.lowestStock, _limits)),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Text(
              p.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.slate900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You get ${rupee(split.youGet)}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.successDeep,
            ),
          ),
          Text(
            p.totalStock > 0 ? '${p.totalStock} units' : 'Out of stock',
            style: const TextStyle(fontSize: 11.5, color: AppColors.slate500),
          ),
        ],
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
          onTap: () => _open(AppRoutes.productAdd),
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF45A9E6), AppColors.primary],
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x40F49A00),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.add, size: 24, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _card(Product p) {
    final on = _onSale[p.id] ?? true;
    final hidden = p.status == ProductStatus.active && !on;
    final dot = stockColor(p.lowestStock, _limits);
    final gst = double.tryParse(p.gstSlab.replaceAll('%', '')) ?? 0;
    final split = PriceBreakupData(mrp: p.minSelling, gstPercent: gst);
    final stripColor = p.isQuick
        ? const Color(0xFFC2410C)
        : const Color(0xFF5B21B6);
    return Opacity(
      opacity: hidden ? 0.7 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEDF2F7)),
          boxShadow: AppColors.cardShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: () => _open(AppRoutes.productDetailOf(p.id)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: p.isQuick
                          ? const [Color(0xFFE5F5FC), Color(0xFFF5FBFE)]
                          : const [Color(0xFFEFEBFF), Color(0xFFF8F6FF)],
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        p.isQuick ? Icons.bolt : Icons.view_in_ar_outlined,
                        size: 16,
                        color: stripColor,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        p.isQuick ? '30 MIN DELIVERY' : 'STANDARD DELIVERY',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: stripColor,
                        ),
                      ),
                      const Spacer(),
                      _statusWidget(p, on),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ProductImagePlaceholder(size: 48, url: p.imageUrl),
                          const SizedBox(width: 10),
                          StockDot(color: dot),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.slate900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      PriceColumns(
                        selling: rupee(p.minSelling),
                        charge: rupee(PriceBreakupData.takshCharge),
                        customerPays: rupee(split.customerPays),
                      ),
                      if (p.status == ProductStatus.rejected &&
                          p.rejectReason != null) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _showReason(p),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 16,
                                color: AppColors.danger,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'View Reason',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      // MRP and stock | You get | the three buttons, all in one row.
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slate500,
                                      ),
                                      children: [
                                        const TextSpan(text: 'MRP: '),
                                        TextSpan(
                                          text: rupee(p.minMrp),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.slate900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text.rich(
                                    TextSpan(
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.slate500,
                                      ),
                                      children: [
                                        const TextSpan(text: 'Stock: '),
                                        TextSpan(
                                          text: p.totalStock > 0
                                              ? '${p.totalStock} units'
                                              : 'Out of stock',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: dot,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _rowDivider(),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                children: [
                                  const Text(
                                    'You get',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.slate500,
                                    ),
                                  ),
                                  Text(
                                    rupee(split.youGet),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.successDeep,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _rowDivider(),
                          _roundBtn(
                            Icons.visibility_outlined,
                            AppColors.slate700,
                            AppColors.line,
                            () => _open(AppRoutes.productDetailOf(p.id)),
                          ),
                          const SizedBox(width: 6),
                          _roundBtn(
                            Icons.edit_outlined,
                            AppColors.slate700,
                            AppColors.line,
                            () => _open(AppRoutes.productEditOf(p.id)),
                          ),
                          const SizedBox(width: 6),
                          _roundBtn(
                            Icons.delete_outline,
                            const Color(0xFFDC2626),
                            const Color(0xFFFCA5A5),
                            () => _confirmDelete(p),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _rowDivider() => Container(
    width: 1,
    height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 8),
    color: const Color(0xFFE2E8F0),
  );

  Widget _roundBtn(
    IconData icon,
    Color color,
    Color border,
    VoidCallback onTap,
  ) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: border),
        ),
        child: Icon(icon, size: 18, color: color),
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
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: on ? AppColors.successDeep : AppColors.slate500,
              ),
            ),
            const SizedBox(width: 6),
            TkToggle(value: on, onChanged: (v) => _toggleSale(p, v)),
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
            Expanded(
              child: Text(
                'Product Rejection Reason',
                style: TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Product: ${p.name}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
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
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.rejectReason ?? '',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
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
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _deleteProduct(p);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(Product product) async {
    try {
      await _repository.delete(product.id);
      if (!mounted) return;
      setState(() => _products.removeWhere((item) => item.id == product.id));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Product deleted.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _toggleSale(Product product, bool value) async {
    final before = _onSale[product.id] ?? product.onSale;
    setState(() => _onSale[product.id] = value);
    try {
      final saved = await _repository.toggleStatus(product.id);
      if (mounted) setState(() => _onSale[product.id] = saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _onSale[product.id] = before);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted) await _loadProducts();
  }

  void _openStockLimits() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Stock colours',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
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
            Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TkButton(
                  'Cancel',
                  outlined: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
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
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.slate700),
          ),
        ],
      ),
    );
  }
}
