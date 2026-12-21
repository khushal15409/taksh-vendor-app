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
  });

  final String sku;
  final Map<String, String> attributes;
  final double mrp;
  final double? salePrice;
  final int stock;
  final bool active;

  double? get discountPercent {
    final s = salePrice;
    if (mrp > 0 && s != null && s <= mrp) {
      return ((mrp - s) / mrp) * 100;
    }
    return null;
  }

  double get sellingPrice => salePrice ?? mrp;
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
    this.origin = 'India',
    this.keywords = const [],
    this.hsnCode = '',
    this.netWeight = '',
    this.gstSlab = '',
    this.returnDays = 7,
    this.manufacturer = '',
    this.manufacturerAddress = '',
    this.packer = '',
    this.packerAddress = '',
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
  final String origin;
  final List<String> keywords;
  final String hsnCode;
  final String netWeight;
  final String gstSlab;
  final int returnDays;
  final String manufacturer;
  final String manufacturerAddress;
  final String packer;
  final String packerAddress;
  final String shortDescription;
  final String description;
  final String approvedBy;
  final String createdAt;
  final String updatedAt;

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
