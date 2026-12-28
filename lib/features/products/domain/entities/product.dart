/// Approval state of a product (web: pending / active / rejected).
enum ProductStatus { pending, active, rejected }

class ProductVariant {
  const ProductVariant({
    required this.sku,
    required this.attributes,
    required this.mrp,
    this.salePrice,
    required this.stock,
    this.active = true,
    this.attributeIds = const {},
  });

  final String sku;
  final Map<String, String> attributes;
  final double mrp;
  final double? salePrice;
  final int stock;
  final bool active;
  final Map<int, int> attributeIds;

  double? get discountPercent {
    final s = salePrice;
    if (mrp > 0 && s != null && s <= mrp) {
      return ((mrp - s) / mrp) * 100;
    }
    return null;
  }

  double get sellingPrice => salePrice ?? mrp;
}

class ProductImageInfo {
  const ProductImageInfo({
    required this.id,
    required this.url,
    required this.primary,
  });
  final String id;
  final String url;
  final bool primary;
}

class ProductReview {
  const ProductReview({
    required this.rating,
    required this.comment,
    required this.date,
    this.verified = true,
    this.approved = true,
  });

  final int rating;
  final String comment;
  final String date;
  final bool verified;
  final bool approved;
}

class ProductRejection {
  const ProductRejection({
    required this.reason,
    this.details,
    required this.type,
    required this.rejectedAt,
    this.rejectedBy = 'Taksh Admin',
    this.resolvedAt,
  });

  final String reason;
  final String? details;
  final String type;
  final String rejectedAt;
  final String rejectedBy;
  final String? resolvedAt;

  bool get resolved => resolvedAt != null;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.status,
    required this.isQuick,
    required this.category,
    this.parentCategory,
    required this.brand,
    required this.pricingType,
    required this.variants,
    this.onSale = true,
    this.rejectReason,
    this.rejectionType,
    this.rejections = const [],
    this.reviews = const [],
    this.imageCount = 3,
    this.imageUrl,
    this.categoryId,
    this.brandId,
    this.images = const [],
    this.origin = 'India',
    this.keywords = const [],
    this.hsnCode = '',
    this.netWeight = '',
    this.gstSlab = '',
    this.returnDays = 7,
    this.manufacturer = '',
    this.manufacturerAddress = '',
    this.manufacturerPincode = '',
    this.packer = '',
    this.packerAddress = '',
    this.packerPincode = '',
    this.foodType = 'none',
    this.shortDescription = '',
    this.description = '',
    this.approvedBy = '',
    this.createdAt = '',
    this.updatedAt = '',
  });

  final String id;
  final String name;
  final String slug;
  final ProductStatus status;
  final bool isQuick;
  final String category;
  final String? parentCategory;
  final String brand;
  final String pricingType;
  final List<ProductVariant> variants;
  final bool onSale;
  final String? rejectReason;
  final String? rejectionType;
  final List<ProductRejection> rejections;
  final List<ProductReview> reviews;
  final int imageCount;
  final String? imageUrl;
  final int? categoryId;
  final int? brandId;
  final List<ProductImageInfo> images;
  final String origin;
  final List<String> keywords;
  final String hsnCode;
  final String netWeight;
  final String gstSlab;
  final int returnDays;
  final String manufacturer;
  final String manufacturerAddress;
  final String manufacturerPincode;
  final String packer;
  final String packerAddress;
  final String packerPincode;
  final String foodType;
  final String shortDescription;
  final String description;
  final String approvedBy;
  final String createdAt;
  final String updatedAt;

  factory Product.fromApi(Map<String, dynamic> json) {
    double number(dynamic value) =>
        value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
    final rawVariants = json['variants'] is List
        ? json['variants'] as List
        : const [];
    final rawImages = json['images'] is List
        ? json['images'] as List
        : const [];
    final category = json['category'];
    final brand = json['brand'];
    final status =
        switch ('${json['status'] ?? json['approval_status'] ?? 'pending'}') {
          'active' || 'approved' => ProductStatus.active,
          'rejected' => ProductStatus.rejected,
          _ => ProductStatus.pending,
        };
    return Product(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      slug: '${json['slug'] ?? ''}',
      status: status,
      isQuick: json['is_quick'] == true || json['is_express_30'] == true,
      category: category is Map
          ? '${category['name'] ?? ''}'
          : '${category ?? ''}',
      parentCategory: json['parent_category']?.toString(),
      brand: brand is Map ? '${brand['name'] ?? ''}' : '${brand ?? ''}',
      pricingType: '${json['pricing_type'] ?? 'NONE_MRP'}',
      onSale: json['on_sale'] == true,
      categoryId: int.tryParse(
        '${json['category_id'] ?? (category is Map ? category['id'] : '')}',
      ),
      brandId: int.tryParse(
        '${json['brand_id'] ?? (brand is Map ? brand['id'] : '')}',
      ),
      variants: [
        for (final row in rawVariants)
          if (row is Map)
            ProductVariant(
              sku: '${row['sku'] ?? ''}',
              attributes: {
                if (row['attributes'] is Map)
                  for (final attr in (row['attributes'] as Map).values)
                    if (attr is Map &&
                        attr['name'] != null &&
                        attr['value'] != null)
                      '${attr['name']}': '${attr['value']}',
              },
              mrp: number(row['price']),
              salePrice: row['sale_price'] == null
                  ? null
                  : number(row['sale_price']),
              stock:
                  (row['stock_qty'] as num?)?.toInt() ??
                  (row['stock'] as num?)?.toInt() ??
                  0,
              active: row['active'] == true || row['status'] == 'active',
              attributeIds: {
                if (row['attributes'] is Map)
                  for (final entry in (row['attributes'] as Map).entries)
                    if (entry.value is Map && entry.value['value_id'] != null)
                      int.tryParse('${entry.key}') ?? 0:
                          int.tryParse('${entry.value['value_id']}') ?? 0,
              }..removeWhere((key, value) => key == 0 || value == 0),
            ),
      ],
      rejectReason: json['reject_reason']?.toString(),
      rejectionType: json['rejection_type']?.toString(),
      imageCount: (json['image_count'] as num?)?.toInt() ?? rawImages.length,
      imageUrl: json['image']?.toString(),
      images: [
        for (final row in rawImages)
          if (row is Map && row['image_url'] != null)
            ProductImageInfo(
              id: '${row['id'] ?? ''}',
              url: '${row['image_url']}',
              primary: row['is_primary'] == true,
            ),
      ],
      origin: '${json['country_of_origin'] ?? json['origin'] ?? 'India'}',
      hsnCode: '${json['hsn_code'] ?? ''}',
      netWeight: '${json['net_weight'] ?? ''}',
      gstSlab: json['gst_slab'] == null
          ? ''
          : '${number(json['gst_slab']).toStringAsFixed(0)}%',
      returnDays: (json['return_days'] as num?)?.toInt() ?? 7,
      manufacturer: '${json['manufacturer_name'] ?? ''}',
      manufacturerAddress: '${json['manufacturer_address'] ?? ''}',
      manufacturerPincode: '${json['manufacturer_pincode'] ?? ''}',
      packer: '${json['packer_name'] ?? ''}',
      packerAddress: '${json['packer_address'] ?? ''}',
      packerPincode: '${json['packer_pincode'] ?? ''}',
      foodType: '${json['food_type'] ?? 'none'}',
      shortDescription: '${json['short_description'] ?? ''}',
      description: '${json['description'] ?? ''}',
      createdAt: '${json['created_at'] ?? ''}',
      updatedAt: '${json['updated_at'] ?? ''}',
    );
  }

  int get totalStock => variants.fold<int>(0, (a, v) => a + v.stock);

  int get lowestStock {
    if (variants.isEmpty) return 0;
    var m = variants.first.stock;
    for (final v in variants) {
      if (v.stock < m) m = v.stock;
    }
    return m;
  }

  double get minMrp {
    if (variants.isEmpty) return 0;
    var m = variants.first.mrp;
    for (final v in variants) {
      if (v.mrp < m) m = v.mrp;
    }
    return m;
  }

  double get minSelling {
    if (variants.isEmpty) return 0;
    var m = variants.first.sellingPrice;
    for (final v in variants) {
      if (v.sellingPrice < m) m = v.sellingPrice;
    }
    return m;
  }

  double get averageRating {
    if (reviews.isEmpty) return 0;
    final sum = reviews.fold<int>(0, (a, r) => a + r.rating);
    return sum / reviews.length;
  }
}
