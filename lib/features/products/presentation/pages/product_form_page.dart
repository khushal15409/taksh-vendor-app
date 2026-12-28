import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/datasources/product_remote_data_source.dart';
import '../../data/mock/product_form_options.dart'
    show pricingTypes, foodTypes, mockHsnSuggestions;
import '../../data/repositories/product_repository.dart';
import '../../domain/entities/product.dart';
import '../widgets/price_breakup.dart';
import '../widgets/stock_dot.dart';

class _VariantRow {
  _VariantRow({required this.label, Map<int, int> attributes = const {}})
    : sku = TextEditingController(),
      price = TextEditingController(),
      sale = TextEditingController(),
      stock = TextEditingController(text: '0'),
      attributes = Map<int, int>.of(attributes);

  final String label;
  final TextEditingController sku;
  final TextEditingController price;
  final TextEditingController sale;
  final TextEditingController stock;
  final Map<int, int> attributes;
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

  ProductFormOptions? _options;
  List<ProductBrandOption> _brandOptions = [];
  List<ProductAttributeOption> _attributeOptions = [];
  List<ProductImageInfo> _existingImages = [];
  final List<XFile> _selectedImages = [];
  bool _loading = true;
  String? _loadError;
  int? _parentId;
  int? _categoryId;
  int? _brandId;
  String? _parent;
  String? _category;
  String? _brand;
  String _pricingType = 'NONE_MRP';
  String _foodType = 'none';
  String? _gst;
  bool _quick = false;
  bool _both = false;
  bool _defaultVariantActive = true;
  bool _existingOnSale = false;
  bool _packerSame = false;
  bool _submitted = false;
  bool _saving = false;

  final Set<String> _pickedAttributes = <String>{};
  final Map<String, Set<String>> _pickedValues = <String, Set<String>>{};
  final List<_VariantRow> _variants = [];

  bool get _isEdit => widget.productId != null;
  ProductRepository get _repository => sl<ProductRepository>();

  @override
  void initState() {
    super.initState();
    for (final c in [_dPrice, _dSale]) {
      c.addListener(_refresh);
    }
    _loadForm();
  }

  Future<void> _loadForm() async {
    try {
      final options = await _repository.options();
      if (!mounted) return;
      setState(() {
        _options = options;
        _brandOptions = options.brands;
        _attributeOptions = options.attributes;
      });
      if (_isEdit) {
        final product = await _repository.detail(widget.productId!);
        if (!mounted) return;
        _fill(product);
        if (product.categoryId != null)
          await _loadCategoryOptions(product.categoryId!, preserve: true);
      }
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = '$error';
        _loading = false;
      });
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
    _mPin.text = p.manufacturerPincode;
    _pName.text = p.packer;
    _pAddr.text = p.packerAddress;
    _pPin.text = p.packerPincode;
    _pricingType = p.pricingType;
    _quick = p.isQuick;
    _existingOnSale = p.onSale;
    _foodType = p.foodType;
    _existingImages = p.images;
    _parent = p.parentCategory;
    _category = p.category;
    _parentId = null;
    for (final category
        in _options?.categories ?? const <ProductCategoryOption>[]) {
      if (category.name == p.parentCategory) _parentId = category.id;
    }
    _categoryId = p.categoryId;
    _brand = p.brand;
    _brandId = p.brandId;
    if (p.gstSlab.isNotEmpty) _gst = p.gstSlab;
    if (p.variants.isNotEmpty) {
      final v = p.variants.first;
      if (p.variants.length == 1 && v.attributeIds.isEmpty) {
        _dSku.text = v.sku;
        _dPrice.text = v.mrp.toStringAsFixed(2);
        _dSale.text = v.salePrice == null
            ? ''
            : v.salePrice!.toStringAsFixed(2);
        _dStock.text = '${v.stock}';
        _defaultVariantActive = v.active;
      } else {
        for (final variant in p.variants) {
          final row =
              _VariantRow(
                  label: variant.attributes.values.join(' / ').isEmpty
                      ? variant.sku
                      : variant.attributes.values.join(' / '),
                  attributes: variant.attributeIds,
                )
                ..sku.text = variant.sku
                ..price.text = variant.mrp.toStringAsFixed(2)
                ..sale.text = variant.salePrice?.toStringAsFixed(2) ?? ''
                ..stock.text = '${variant.stock}'
                ..active = variant.active;
          _variants.add(row);
        }
      }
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

  double get _gstPercent =>
      double.tryParse((_gst ?? '0').replaceAll('%', '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return TkScaffold(
        title: _isEdit ? 'Edit Product' : 'Add Product',
        isRoot: false,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null || _options == null) {
      return TkScaffold(
        title: _isEdit ? 'Edit Product' : 'Add Product',
        isRoot: false,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_loadError ?? 'Product options could not be loaded.'),
          ),
        ),
      );
    }
    ProductCategoryOption? selectedParent;
    for (final category in _options!.categories) {
      if (category.id == _parentId) selectedParent = category;
    }
    final children =
        selectedParent?.children.map((c) => c.name).toList() ?? <String>[];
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
            PriceBreakupCard(
              mrp: _breakupMrp,
              gstPercent: _gstPercent,
              title: 'You get - price breakup',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TkButton('Cancel', outlined: true, onPressed: _back),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TkButton(
                    _saving
                        ? 'Saving...'
                        : (_isEdit ? 'Update Product' : 'Add Product'),
                    onPressed: _saving ? null : _submit,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _loadCategoryOptions(
    int categoryId, {
    bool preserve = false,
  }) async {
    try {
      final options = await _repository.options(categoryId: categoryId);
      if (!mounted) return;
      setState(() {
        _brandOptions = options.brands;
        _attributeOptions = options.attributes;
        if (!preserve &&
            _brandId != null &&
            !options.brands.any((brand) => brand.id == _brandId)) {
          _brandId = null;
          _brand = null;
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _selectParent(String? name) {
    ProductCategoryOption? selected;
    for (final category in _options!.categories) {
      if (category.name == name) selected = category;
    }
    setState(() {
      _parent = name;
      _parentId = selected?.id;
      _category = null;
      _categoryId = null;
      _brand = null;
      _brandId = null;
      _brandOptions = [];
      _attributeOptions = [];
    });
  }

  void _selectCategory(String? name) {
    ProductCategoryOption? selected;
    for (final parent in _options!.categories) {
      if (parent.id != _parentId) continue;
      for (final category in parent.children) {
        if (category.name == name) selected = category;
      }
    }
    setState(() {
      _category = name;
      _categoryId = selected?.id;
      if (selected?.deliveryType != 'both') _both = false;
      if (selected?.deliveryType == 'express_30') _quick = true;
      if (selected?.deliveryType == 'standard_delivery') _quick = false;
    });
    if (selected != null) _loadCategoryOptions(selected.id);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.products);
    }
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final okForm = _formKey.currentState?.validate() ?? false;
    if (!okForm || _categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the highlighted fields.')),
      );
      return;
    }
    final variants = <Map<String, dynamic>>[];
    if (_variants.isNotEmpty) {
      for (final variant in _variants) {
        final price = double.tryParse(variant.price.text.trim());
        if (variant.sku.text.trim().isEmpty || price == null || price <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Enter a valid SKU and price for every variant.'),
            ),
          );
          return;
        }
        variants.add({
          'sku': variant.sku.text.trim(),
          'price': price,
          'sale_price': double.tryParse(variant.sale.text.trim()),
          'stock_qty': int.tryParse(variant.stock.text.trim()) ?? 0,
          'status': variant.active ? 'active' : 'inactive',
          'attributes': {
            for (final entry in variant.attributes.entries)
              '${entry.key}': entry.value,
          },
        });
      }
    } else {
      final price = double.tryParse(_dPrice.text.trim());
      if (_dSku.text.trim().isEmpty || price == null || price <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter the default variant SKU and a valid MRP.'),
          ),
        );
        return;
      }
      variants.add({
        'sku': _dSku.text.trim(),
        'price': price,
        'sale_price': double.tryParse(_dSale.text.trim()),
        'stock_qty': int.tryParse(_dStock.text.trim()) ?? 0,
        'status': _defaultVariantActive ? 'active' : 'inactive',
        'attributes': <String, int>{},
      });
    }

    final fields = <String, String>{
      'name': _name.text.trim(),
      'category_id': '$_categoryId',
      'pricing_type': _pricingType,
      'is_express_30': _quick ? '1' : '0',
      'create_both': _both ? '1' : '0',
      if (_isEdit) 'status': _existingOnSale ? 'active' : 'inactive',
      'food_type': _quick || _both ? _foodType : 'none',
      'short_description': _short.text.trim(),
      'description': _desc.text.trim(),
      'hsn_code': _hsn.text.trim(),
      'net_weight': _weight.text.trim(),
      'country_of_origin': _origin.text.trim(),
      'manufacturer_name': _mName.text.trim(),
      'manufacturer_address': _mAddr.text.trim(),
      'manufacturer_pincode': _mPin.text.trim(),
      'packer_name': _packerSame ? _mName.text.trim() : _pName.text.trim(),
      'packer_address': _packerSame ? _mAddr.text.trim() : _pAddr.text.trim(),
      'packer_pincode': _packerSame ? _mPin.text.trim() : _pPin.text.trim(),
      if (_brandId != null) 'brand_id': '$_brandId',
      if (_gst != null) 'gst_slab': _gst!.replaceAll('%', ''),
    };

    setState(() => _saving = true);
    try {
      await _repository.save(
        id: widget.productId,
        fields: fields,
        variants: variants,
        imagePaths: _selectedImages.map((image) => image.path).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit ? 'Product updated.' : 'Product submitted for approval.',
          ),
        ),
      );
      _back();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---- sections ----

  Widget _basicInfo(List<String> subCats) {
    return _section('Basic Information', [
      _sub('Product'),
      _field(
        'Product Name *',
        _name,
        hint: 'Enter product name',
        max: 255,
        required: true,
        msg: 'Product name is required!',
      ),
      TkDropdown(
        label: 'Parent category *',
        items: _options!.categories.map((category) => category.name).toList(),
        value: _parent,
        hint: 'Select parent category',
        onChanged: _selectParent,
      ),
      const SizedBox(height: 14),
      TkDropdown(
        label: 'Category *',
        items: subCats,
        value: _category,
        hint: 'Select category',
        onChanged: _selectCategory,
      ),
      if (_submitted && _category == null) _err('Category is required!'),
      const SizedBox(height: 14),
      TkDropdown(
        label: 'Brand',
        items: _brandOptions.map((brand) => brand.name).toList(),
        value: _brand,
        hint: 'Select Brand',
        onChanged: (v) {
          final selected = _brandOptions
              .where((brand) => brand.name == v)
              .toList();
          setState(() {
            _brand = v;
            _brandId = selected.isEmpty ? null : selected.first.id;
          });
        },
      ),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Brands follow the category you pick. Not listed? Use Add brand.',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),
          TextButton.icon(
            onPressed: _addBrand,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Add brand'),
          ),
        ],
      ),
      _sub('Selling setup'),
      TkDropdown(
        label: 'Pricing Type',
        items: pricingTypes.values.toList(),
        value: pricingTypes[_pricingType],
        onChanged: (v) => setState(
          () => _pricingType = pricingTypes.entries
              .firstWhere((e) => e.value == v)
              .key,
        ),
      ),
      const SizedBox(height: 14),
      TkDropdown(
        label: 'GST Slab',
        items:
            (_options!.gstSlabs.isEmpty
                    ? const [0, 5, 12, 18, 28]
                    : _options!.gstSlabs)
                .map((slab) => '${slab.toStringAsFixed(0)}%')
                .toList(),
        value: _gst,
        hint: 'Select slab',
        onChanged: (v) => setState(() => _gst = v),
      ),
      const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text(
          'The MRP already includes GST. The slab splits it.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ),
      _sub('Delivery'),
      _switchRow(
        '30 mins Delivery',
        'On: sold only for 30 minute delivery. Off: a standard product.',
        _quick,
        (v) => setState(() {
          _quick = v;
          if (v) _both = false;
        }),
      ),
      _switchRow(
        'Both (Quick + Standard)',
        'On: saving creates 2 products with the same details, one Quick and one Standard',
        _both,
        (v) => setState(() {
          _both = v;
          if (v) _quick = false;
        }),
      ),
      if (_quick || _both) ...[
        TkDropdown(
          label: 'Food type',
          items: foodTypes.values.toList(),
          value: foodTypes[_foodType],
          onChanged: (v) => setState(
            () => _foodType = foodTypes.entries
                .firstWhere((e) => e.value == v)
                .key,
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'Asked for because this is a 30 minute product.',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
        const SizedBox(height: 10),
      ],
      const TkTextField(
        label: 'Return window',
        initialValue: '7 days',
        readOnly: true,
      ),
      const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text(
          'Set by Taksh for every product. Get in touch if it needs changing.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ),
      _sub('About this product'),
      _field(
        'Short Description',
        _short,
        hint: 'One or two lines for the product card',
        max: 500,
        lines: 3,
      ),
      _field(
        'Description',
        _desc,
        hint: 'Everything the customer should know about this product',
        lines: 5,
      ),
    ]);
  }

  Widget _images() {
    return _section('Product Images', [
      InkWell(
        onTap: _pickImages,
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
              Icon(
                Icons.cloud_upload_outlined,
                size: 36,
                color: Color(0xFF94A3B8),
              ),
              SizedBox(height: 8),
              Text(
                'Tap to upload images',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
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
      if (_existingImages.isNotEmpty || _selectedImages.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final image in _existingImages)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ProductImagePlaceholder(size: 76, url: image.url),
                  Positioned(
                    right: -6,
                    top: -6,
                    child: InkWell(
                      onTap: () => _deleteExistingImage(image),
                      child: const CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.danger,
                        child: Icon(Icons.close, size: 12, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            for (final image in _selectedImages)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(image.path),
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: -6,
                    top: -6,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _selectedImages.remove(image)),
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
          Expanded(
            child: _field(
              'HSN Code',
              _hsn,
              hint: 'e.g. 6109',
              max: 20,
              bottom: 0,
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: OutlinedButton(
              onPressed: _suggestHsn,
              child: const Text('Suggest'),
            ),
          ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.only(top: 4, bottom: 14),
        child: Text(
          'Find your HSN code on the GST portal (services.gst.gov.in).',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ),
      _field(
        'Net Weight (gms)',
        _weight,
        hint: '0',
        keyboard: TextInputType.number,
      ),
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
          const Expanded(
            child: Text('Same as manufacturer', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
      _field('Name', _pName, max: 255, readOnly: _packerSame),
      _field('Address', _pAddr, max: 500, readOnly: _packerSame),
      _field(
        'Pincode',
        _pPin,
        max: 10,
        keyboard: TextInputType.number,
        readOnly: _packerSame,
        bottom: 0,
      ),
    ]);
  }

  Widget _attributesAndVariants() {
    return _section('Product Attributes & Product Variants', [
      const Text(
        'Select Attributes',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.slate700,
        ),
      ),
      const SizedBox(height: 8),
      for (final a in _attributeOptions)
        if (a.values.isNotEmpty) _attributeTile(a),
      if (_pickedAttributes.isNotEmpty) ...[
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TkButton(
            'Generate Variants',
            icon: Icons.auto_awesome,
            onPressed: _generateVariants,
          ),
        ),
      ],
      if (_variants.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Text(
          'Product Variants',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < _variants.length; i++) _variantCard(i),
      ],
    ]);
  }

  Widget _attributeTile(ProductAttributeOption attribute) {
    final id = '${attribute.id}';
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
              Text(
                attribute.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (on)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final option in attribute.values)
                    FilterChip(
                      label: Text(option.value),
                      selected: picked.contains('${option.id}'),
                      selectedColor: AppColors.primarySoft,
                      checkmarkColor: AppColors.primary,
                      onSelected: (sel) => setState(() {
                        final set = _pickedValues.putIfAbsent(
                          id,
                          () => <String>{},
                        );
                        if (sel) {
                          set.add('${option.id}');
                        } else {
                          set.remove('${option.id}');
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
    final axes =
        <
          ({
            ProductAttributeOption attribute,
            List<ProductAttributeValueOption> values,
          })
        >[];
    for (final attribute in _attributeOptions) {
      final selected = _pickedValues['${attribute.id}'] ?? <String>{};
      if (_pickedAttributes.contains('${attribute.id}') &&
          selected.isNotEmpty) {
        axes.add((
          attribute: attribute,
          values: attribute.values
              .where((value) => selected.contains('${value.id}'))
              .toList(),
        ));
      }
    }
    if (axes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pick at least one value for the selected attributes.'),
        ),
      );
      return;
    }
    var combos = <Map<int, int>>[<int, int>{}];
    for (final axis in axes) {
      final next = <Map<int, int>>[];
      for (final combination in combos) {
        for (final value in axis.values) {
          next.add({...combination, axis.attribute.id: value.id});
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
        ..addAll(
          combos.map((combination) {
            final labels = <String>[];
            for (final axis in axes) {
              final value = axis.values
                  .where(
                    (option) => option.id == combination[axis.attribute.id],
                  )
                  .toList();
              if (value.isNotEmpty)
                labels.add('${axis.attribute.name}: ${value.first.value}');
            }
            return _VariantRow(
              label: labels.join(' / '),
              attributes: combination,
            );
          }),
        );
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
                child: Text(
                  v.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.attributes,
                  ),
                ),
              ),
              IconButton(
                onPressed: () =>
                    setState(() => _variants.removeAt(i).dispose()),
                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              ),
            ],
          ),
          TkTextField(
            label: 'SKU *',
            controller: v.sku,
            hint: 'Enter SKU',
            maxLength: 255,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TkTextField(
                  label: 'MRP *',
                  controller: v.price,
                  hint: '0.00',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TkTextField(
                  label: 'Sale Price',
                  controller: v.sale,
                  hint: '0.00',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TkTextField(
                  label: 'Stock Quantity *',
                  controller: v.stock,
                  hint: '0',
                  keyboardType: TextInputType.number,
                ),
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
    if (_variants.isNotEmpty) return const SizedBox.shrink();
    return _section('Default Variant (Optional - if no attributes selected)', [
      _field('SKU', _dSku, hint: 'Enter SKU', max: 255),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _field(
              'MRP',
              _dPrice,
              hint: '0.00',
              keyboard: TextInputType.number,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _field(
              'Sale Price',
              _dSale,
              hint: '0.00',
              keyboard: TextInputType.number,
            ),
          ),
        ],
      ),
      _field(
        'Stock Quantity *',
        _dStock,
        hint: '0',
        keyboard: TextInputType.number,
        required: true,
        msg: 'Stock quantity is required!',
        bottom: 0,
      ),
    ]);
  }

  // ---- helpers ----

  void _addBrand() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add brand'),
        content: TkTextField(
          label: 'Brand name',
          controller: ctrl,
          hint: 'Enter brand name',
          maxLength: 255,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final n = ctrl.text.trim();
              if (n.isEmpty || _categoryId == null) return;
              Navigator.of(ctx).pop();
              try {
                final brand = await _repository.addBrand(
                  name: n,
                  categoryId: _categoryId!,
                );
                if (!mounted) return;
                setState(() {
                  _brandOptions = [
                    ..._brandOptions.where((item) => item.id != brand.id),
                    brand,
                  ];
                  _brand = brand.name;
                  _brandId = brand.id;
                });
              } catch (error) {
                if (mounted)
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('$error')));
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  Future<void> _pickImages() async {
    try {
      final picked = await ImagePicker().pickMultiImage(
        imageQuality: 85,
        maxWidth: 2400,
      );
      if (!mounted || picked.isEmpty) return;
      setState(() => _selectedImages.addAll(picked));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _deleteExistingImage(ProductImageInfo image) async {
    if (!_isEdit) return;
    try {
      await _repository.deleteImage(widget.productId!, image.id);
      if (mounted)
        setState(
          () => _existingImages.removeWhere((item) => item.id == image.id),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  void _suggestHsn() {
    final list =
        mockHsnSuggestions[_category] ?? const <String>['6109', '0910', '1101'];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _category == null
                    ? 'Suggested HSN codes'
                    : 'HSN codes for $_category',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              for (final h in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    h,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _sub(String t) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6, bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        t.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  Widget _err(String m) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      m,
      style: const TextStyle(fontSize: 12, color: AppColors.danger),
    ),
  );

  Widget _switchRow(
    String title,
    String sub,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: AppColors.primary,
            onChanged: onChanged,
          ),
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
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.slate700,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: c,
            maxLength: max,
            maxLines: lines,
            readOnly: readOnly,
            keyboardType: keyboard,
            validator: required
                ? (v) => (v == null || v.trim().isEmpty)
                      ? (msg ?? 'This field is required')
                      : null
                : null,
            decoration: InputDecoration(hintText: hint, counterText: ''),
          ),
        ],
      ),
    );
  }
}
