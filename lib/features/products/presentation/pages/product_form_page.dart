import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../attributes/data/mock/attribute_mock.dart';
import '../../data/mock/product_form_options.dart';
import '../../data/mock/product_mock.dart';
import '../../domain/entities/product.dart';
import '../widgets/price_breakup.dart';
import '../widgets/stock_dot.dart';

class _VariantRow {
  _VariantRow({required this.label})
      : sku = TextEditingController(),
        price = TextEditingController(),
        sale = TextEditingController(),
        stock = TextEditingController(text: '0');

  final String label;
  final TextEditingController sku;
  final TextEditingController price;
  final TextEditingController sale;
  final TextEditingController stock;
  bool active = true;

  void dispose() {
    sku.dispose();
    price.dispose();
    sale.dispose();
    stock.dispose();
  }
}

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.productId});

  final String? productId;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _short = TextEditingController();
  final _desc = TextEditingController();
  final _hsn = TextEditingController();
  final _weight = TextEditingController();
  final _origin = TextEditingController(text: 'India');
  final _mName = TextEditingController();
  final _mAddr = TextEditingController();
  final _mPin = TextEditingController();
  final _pName = TextEditingController();
  final _pAddr = TextEditingController();
  final _pPin = TextEditingController();
  // Default variant
  final _dSku = TextEditingController();
  final _dPrice = TextEditingController();
  final _dSale = TextEditingController();
  final _dStock = TextEditingController(text: '0');

  final List<String> _brands = List<String>.of(mockBrands);
  String? _parent;
  String? _category;
  String? _brand;
  String _pricingType = 'NONE_MRP';
  String _foodType = 'none';
  String? _gst;
  bool _quick = false;
  bool _both = false;
  bool _packerSame = false;
  int _imageCount = 0;
  bool _submitted = false;

  final Set<String> _pickedAttributes = <String>{};
  final Map<String, Set<String>> _pickedValues = <String, Set<String>>{};
  final List<_VariantRow> _variants = [];

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    for (final c in [_dPrice, _dSale]) {
      c.addListener(_refresh);
    }
    final id = widget.productId;
    if (id != null) {
      for (final p in mockProducts) {
        if (p.id == id) _fill(p);
      }
    }
  }

  void _fill(Product p) {
    _name.text = p.name;
    _short.text = p.shortDescription;
    _desc.text = p.description;
    _hsn.text = p.hsnCode;
    _weight.text = p.netWeight;
    _origin.text = p.origin;
    _mName.text = p.manufacturer;
    _mAddr.text = p.manufacturerAddress;
    _pName.text = p.packer;
    _pAddr.text = p.packerAddress;
    _pricingType = p.pricingType;
    _quick = p.isQuick;
    _imageCount = p.imageCount;
    if (gstSlabs.contains(p.gstSlab)) _gst = p.gstSlab;
    if (_brands.contains(p.brand)) _brand = p.brand;
    final parent = p.parentCategory;
    if (parent != null && mockCategoryTree.containsKey(parent)) {
      _parent = parent;
      if (mockCategoryTree[parent]!.contains(p.category)) _category = p.category;
    }
    if (p.variants.isNotEmpty) {
      final v = p.variants.first;
      _dSku.text = v.sku;
      _dPrice.text = v.mrp.toStringAsFixed(0);
      _dSale.text = v.salePrice == null ? '' : v.salePrice!.toStringAsFixed(0);
      _dStock.text = '${v.stock}';
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in [
      _name, _short, _desc, _hsn, _weight, _origin, _mName, _mAddr, _mPin, //
      _pName, _pAddr, _pPin, _dSku, _dPrice, _dSale, _dStock,
    ]) {
      c.dispose();
    }
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  double get _breakupMrp {
    final sale = double.tryParse(_dSale.text.trim());
    final mrp = double.tryParse(_dPrice.text.trim());
    if (sale != null && sale > 0) return sale;
    return mrp ?? 0;
  }

  double get _gstPercent => double.tryParse((_gst ?? '0').replaceAll('%', '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final children = _parent == null ? <String>[] : (mockCategoryTree[_parent] ?? <String>[]);
    return TkScaffold(
      title: _isEdit ? 'Edit Product' : 'Add Product',
      route: AppRoutes.products,
      isRoot: false,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _basicInfo(children),
            const SizedBox(height: 16),
            _images(),
            const SizedBox(height: 16),
            _invoiceDetails(),
            const SizedBox(height: 16),
            _attributesAndVariants(),
            const SizedBox(height: 16),
            _defaultVariant(),
            const SizedBox(height: 16),
            PriceBreakupCard(mrp: _breakupMrp, gstPercent: _gstPercent, title: 'You get - price breakup'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: TkButton('Cancel', outlined: true, onPressed: _back)),
                const SizedBox(width: 12),
                Expanded(child: TkButton(_isEdit ? 'Update Product' : 'Add Product', onPressed: _submit)),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.products);
    }
  }

  void _submit() {
    setState(() => _submitted = true);
    final okForm = _formKey.currentState?.validate() ?? false;
    if (!okForm || _category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Product updated (demo)' : 'Product submitted for approval (demo)')),
    );
    _back();
  }

  // ---- sections ----

  Widget _basicInfo(List<String> subCats) {
    return _section('Basic Information', [
      _sub('Product'),
      _field('Product Name *', _name, hint: 'Enter product name', max: 255, required: true, msg: 'Product name is required!'),
      TkDropdown(
        label: 'Parent category *',
        items: mockCategoryTree.keys.toList(),
        value: _parent,
        hint: 'Select parent category',
        onChanged: (v) => setState(() {
          _parent = v;
          _category = null;
        }),
      ),
      const SizedBox(height: 14),
      TkDropdown(
        label: 'Category *',
        items: subCats,
        value: _category,
        hint: 'Select category',
        onChanged: (v) => setState(() => _category = v),
      ),
      if (_submitted && _category == null) _err('Category is required!'),
      const SizedBox(height: 14),
      TkDropdown(
        label: 'Brand',
        items: _brands,
        value: _brand,
        hint: 'Select Brand',
        onChanged: (v) => setState(() => _brand = v),
      ),
      Row(
        children: [
          const Expanded(
            child: Text('Brands follow the category you pick. Not listed? Use Add brand.',
                style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ),
          TextButton.icon(onPressed: _addBrand, icon: const Icon(Icons.add, size: 16), label: const Text('Add brand')),
        ],
      ),
      _sub('Selling setup'),
      TkDropdown(
        label: 'Pricing Type',
        items: pricingTypes.values.toList(),
        value: pricingTypes[_pricingType],
        onChanged: (v) => setState(() => _pricingType = pricingTypes.entries.firstWhere((e) => e.value == v).key),
      ),
      const SizedBox(height: 14),
      TkDropdown(
        label: 'GST Slab',
        items: gstSlabs,
        value: _gst,
        hint: 'Select slab',
        onChanged: (v) => setState(() => _gst = v),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text('The MRP already includes GST. The slab splits it.',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ),
      _sub('Delivery'),
      _switchRow('30 mins Delivery', 'On: sold only for 30 minute delivery. Off: a standard product.', _quick,
          (v) => setState(() {
                _quick = v;
                if (v) _both = false;
              })),
      _switchRow('Both (Quick + Standard)', 'On: saving creates 2 products with the same details, one Quick and one Standard',
          _both, (v) => setState(() {
                _both = v;
                if (v) _quick = false;
              })),
      if (_quick || _both) ...[
        TkDropdown(
          label: 'Food type',
          items: foodTypes.values.toList(),
          value: foodTypes[_foodType],
          onChanged: (v) => setState(() => _foodType = foodTypes.entries.firstWhere((e) => e.value == v).key),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Asked for because this is a 30 minute product.',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ),
        const SizedBox(height: 10),
      ],
      const TkTextField(label: 'Return window', initialValue: '7 days', readOnly: true),
      const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text('Set by Taksh for every product. Get in touch if it needs changing.',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ),
      _sub('About this product'),
      _field('Short Description', _short,
          hint: 'One or two lines for the product card', max: 500, lines: 3),
      _field('Description', _desc, hint: 'Everything the customer should know about this product', lines: 5),
    ]);
  }

  Widget _images() {
    return _section('Product Images', [
      InkWell(
        onTap: () => setState(() => _imageCount += 1),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.slateBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            children: [
              Icon(Icons.cloud_upload_outlined, size: 36, color: Color(0xFF94A3B8)),
              SizedBox(height: 8),
              Text('Tap to upload images', style: TextStyle(fontWeight: FontWeight.w600)),
              SizedBox(height: 4),
              Text(
                'Accepted formats: JPG, PNG, GIF, WEBP (Max: 15MB each). You can select multiple images.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
      if (_imageCount > 0) ...[
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _imageCount; i++)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const ProductImagePlaceholder(size: 76),
                  Positioned(
                    right: -6,
                    top: -6,
                    child: InkWell(
                      onTap: () => setState(() => _imageCount -= 1),
                      child: const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.danger,
                        child: Icon(Icons.close, size: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    ]);
  }

  Widget _invoiceDetails() {
    return _section('Invoice & label details', [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: _field('HSN Code', _hsn, hint: 'e.g. 6109', max: 20, bottom: 0)),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: OutlinedButton(onPressed: _suggestHsn, child: const Text('Suggest')),
          ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.only(top: 4, bottom: 14),
        child: Text('Find your HSN code on the GST portal (services.gst.gov.in).',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ),
      _field('Net Weight (gms)', _weight, hint: '0', keyboard: TextInputType.number),
      _field('Country of Origin', _origin, hint: 'India', max: 100),
      _sub('Manufacturer'),
      _field('Name', _mName, max: 255),
      _field('Address', _mAddr, max: 500),
      _field('Pincode', _mPin, max: 10, keyboard: TextInputType.number),
      _sub('Packer'),
      Row(
        children: [
          Checkbox(
            value: _packerSame,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() {
              _packerSame = v ?? false;
              if (_packerSame) {
                _pName.text = _mName.text;
                _pAddr.text = _mAddr.text;
                _pPin.text = _mPin.text;
              }
            }),
          ),
          const Expanded(child: Text('Same as manufacturer', style: TextStyle(fontSize: 13))),
        ],
      ),
      _field('Name', _pName, max: 255, readOnly: _packerSame),
      _field('Address', _pAddr, max: 500, readOnly: _packerSame),
      _field('Pincode', _pPin, max: 10, keyboard: TextInputType.number, readOnly: _packerSame, bottom: 0),
    ]);
  }

  Widget _attributesAndVariants() {
    return _section('Product Attributes & Product Variants', [
      const Text('Select Attributes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
      const SizedBox(height: 8),
      for (final a in mockAttributes)
        if (a.values.isNotEmpty) _attributeTile(a.id, a.name, [for (final v in a.values) v.value]),
      if (_pickedAttributes.isNotEmpty) ...[
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TkButton('Generate Variants', icon: Icons.auto_awesome, onPressed: _generateVariants),
        ),
      ],
      if (_variants.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Text('Product Variants', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (var i = 0; i < _variants.length; i++) _variantCard(i),
      ],
    ]);
  }

  Widget _attributeTile(String id, String name, List<String> values) {
    final on = _pickedAttributes.contains(id);
    final picked = _pickedValues[id] ?? <String>{};
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: on,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() {
                  if (v ?? false) {
                    _pickedAttributes.add(id);
                  } else {
                    _pickedAttributes.remove(id);
                    _pickedValues.remove(id);
                  }
                }),
              ),
              Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          if (on)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final v in values)
                    FilterChip(
                      label: Text(v),
                      selected: picked.contains(v),
                      selectedColor: AppColors.primarySoft,
                      checkmarkColor: AppColors.primary,
                      onSelected: (sel) => setState(() {
                        final set = _pickedValues.putIfAbsent(id, () => <String>{});
                        if (sel) {
                          set.add(v);
                        } else {
                          set.remove(v);
                        }
                      }),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _generateVariants() {
    final lists = <List<String>>[];
    for (final a in mockAttributes) {
      if (_pickedAttributes.contains(a.id)) {
        final vals = (_pickedValues[a.id] ?? <String>{}).toList();
        if (vals.isNotEmpty) {
          lists.add(['${a.name}: ${vals.first}', ...vals.skip(1).map((v) => '${a.name}: $v')]);
        }
      }
    }
    if (lists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick at least one value for the selected attributes.')),
      );
      return;
    }
    var combos = <List<String>>[<String>[]];
    for (final l in lists) {
      final next = <List<String>>[];
      for (final c in combos) {
        for (final v in l) {
          next.add([...c, v]);
        }
      }
      combos = next;
    }
    for (final v in _variants) {
      v.dispose();
    }
    setState(() {
      _variants
        ..clear()
        ..addAll(combos.map((c) => _VariantRow(label: c.join(' / '))));
    });
  }

  Widget _variantCard(int i) {
    final v = _variants[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slateBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(v.label, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.attributes)),
              ),
              IconButton(
                onPressed: () => setState(() => _variants.removeAt(i).dispose()),
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              ),
            ],
          ),
          TkTextField(label: 'SKU *', controller: v.sku, hint: 'Enter SKU', maxLength: 255),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TkTextField(label: 'MRP *', controller: v.price, hint: '0.00', keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TkTextField(label: 'Sale Price', controller: v.sale, hint: '0.00', keyboardType: TextInputType.number),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TkTextField(label: 'Stock Quantity *', controller: v.stock, hint: '0', keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TkDropdown(
                  label: 'Status',
                  items: const ['Active', 'Inactive'],
                  value: v.active ? 'Active' : 'Inactive',
                  onChanged: (s) => setState(() => v.active = s == 'Active'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _defaultVariant() {
    return _section('Default Variant (Optional - if no attributes selected)', [
      _field('SKU', _dSku, hint: 'Enter SKU', max: 255),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _field('MRP', _dPrice, hint: '0.00', keyboard: TextInputType.number)),
          const SizedBox(width: 10),
          Expanded(child: _field('Sale Price', _dSale, hint: '0.00', keyboard: TextInputType.number)),
        ],
      ),
      _field('Stock Quantity *', _dStock, hint: '0', keyboard: TextInputType.number, required: true, msg: 'Stock quantity is required!', bottom: 0),
    ]);
  }

  // ---- helpers ----

  void _addBrand() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add brand'),
        content: TkTextField(label: 'Brand name', controller: ctrl, hint: 'Enter brand name', maxLength: 255),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final n = ctrl.text.trim();
              Navigator.of(ctx).pop();
              if (n.isNotEmpty && !_brands.contains(n)) {
                setState(() {
                  _brands.add(n);
                  _brand = n;
                });
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  void _suggestHsn() {
    final list = mockHsnSuggestions[_category] ?? const <String>['6109', '0910', '1101'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _category == null ? 'Suggested HSN codes' : 'HSN codes for $_category',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final h in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(h, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    setState(() => _hsn.text = h);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TkSectionTitle(title),
        TkCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ],
    );
  }

  Widget _sub(String t) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6, bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
      child: Text(
        t.toUpperCase(),
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.primaryDark),
      ),
    );
  }

  Widget _err(String m) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(m, style: const TextStyle(fontSize: 12, color: AppColors.danger)),
      );

  Widget _switchRow(String title, String sub, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
          Switch(value: value, activeColor: AppColors.primary, onChanged: onChanged),
        ],
      ),
    );
  }

  /// Labelled text input with optional required validation, in the web form style.
  Widget _field(
    String label,
    TextEditingController c, {
    String? hint,
    int? max,
    int lines = 1,
    bool required = false,
    String? msg,
    TextInputType? keyboard,
    bool readOnly = false,
    double bottom = 14,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
          const SizedBox(height: 6),
          TextFormField(
            controller: c,
            maxLength: max,
            maxLines: lines,
            readOnly: readOnly,
            keyboardType: keyboard,
            validator: required
                ? (v) => (v == null || v.trim().isEmpty) ? (msg ?? 'This field is required') : null
                : null,
            decoration: InputDecoration(hintText: hint, counterText: ''),
          ),
        ],
      ),
    );
  }
}
