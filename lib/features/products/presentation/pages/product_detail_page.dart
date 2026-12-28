import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../dashboard/presentation/widgets/order_status_grid.dart';
import '../../domain/entities/product.dart';
import '../../data/repositories/product_repository.dart';
import '../widgets/price_breakup.dart';
import '../widgets/stock_dot.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final String productId;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  int _variantIndex = 0;
  late Future<Product> _productFuture;

  @override
  void initState() {
    super.initState();
    _productFuture = sl<ProductRepository>().detail(widget.productId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Product>(
      future: _productFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const TkScaffold(
            title: 'Product Details',
            isRoot: false,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return TkScaffold(
            title: 'Product Details',
            isRoot: false,
            body: TkEmptyState(
              message: snapshot.error?.toString() ?? 'Product not found',
              icon: Icons.inventory_2_outlined,
            ),
          );
        }
        return _buildProduct(context, snapshot.data!);
      },
    );
  }

  Widget _buildProduct(BuildContext context, Product p) {
    final gst = double.tryParse(p.gstSlab.replaceAll('%', '')) ?? 0;
    final idx = p.variants.isEmpty
        ? -1
        : (_variantIndex < p.variants.length ? _variantIndex : 0);
    return TkScaffold(
      title: 'Product Details',
      route: AppRoutes.products,
      isRoot: false,
      actions: [
        TextButton(
          onPressed: () => context.push(AppRoutes.productEditOf(p.id)),
          child: const Text(
            'Edit',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
      body: TkStickyCountsList(
        name: 'product-detail',
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        before: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _hero(p),
          ),
          const SizedBox(height: 12),
          if (p.status == ProductStatus.rejected && p.rejectReason != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _rejectedBanner(p),
            ),
            const SizedBox(height: 12),
          ],
        ],
        counts: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _summary(p),
        ),
        children: [
          _images(p),
          const SizedBox(height: 14),
          _basicInfo(p),
          const SizedBox(height: 14),
          _variants(p),
          if (idx >= 0) ...[const SizedBox(height: 16), _breakup(p, idx, gst)],
          const SizedBox(height: 14),
          _reviews(p),
          const SizedBox(height: 14),
          _rejectionHistory(p),
          const SizedBox(height: 14),
          _status(p),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _rejectedBanner(Product p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Rejected',
                  style: TextStyle(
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
                if (p.rejectionType != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Rejection Type: ${_cap(p.rejectionType!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB91C1C),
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

  Widget _summary(Product p) {
    final active = p.variants.where((v) => v.active).length;
    final rating = p.reviews.isEmpty ? '-' : p.averageRating.toStringAsFixed(1);
    Widget tile(IconData icon, Color color, String value, String label) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEDF2F7)),
          ),
          child: Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.slate500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        tile(
          Icons.inventory_2_outlined,
          AppColors.products,
          '${p.totalStock}',
          'Total stock',
        ),
        const SizedBox(width: 8),
        tile(
          Icons.layers_outlined,
          AppColors.attributes,
          '${p.variants.length}',
          '$active active variants',
        ),
        const SizedBox(width: 8),
        tile(
          Icons.image_outlined,
          AppColors.kpi,
          '${p.imageCount}',
          p.imageCount > 0 ? 'Images' : 'No images',
        ),
        const SizedBox(width: 8),
        tile(
          Icons.star_outline,
          AppColors.warning,
          rating,
          '${p.reviews.length} review${p.reviews.length == 1 ? '' : 's'}',
        ),
      ],
    );
  }

  Widget _hero(Product p) {
    final label = p.status == ProductStatus.active
        ? 'Approved'
        : (p.status == ProductStatus.pending ? 'Pending Approval' : 'Rejected');
    final color = p.status == ProductStatus.active
        ? AppColors.success
        : (p.status == ProductStatus.pending
              ? AppColors.warning
              : AppColors.danger);
    final from = p.variants.isEmpty ? null : p.minSelling;
    return AccentCard(
      accent: color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductImagePlaceholder(size: 72, url: p.imageUrl),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Product #${p.id} \u00B7 ${p.slug}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        TkBadge(label, color: color),
                        TkBadge(
                          p.isQuick ? '30 min delivery' : 'Standard delivery',
                          color: p.isQuick
                              ? AppColors.primaryDark
                              : AppColors.slate500,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (from != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.slateBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderHeader),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Starting price',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.slate500,
                      ),
                    ),
                  ),
                  Text(
                    rupee(from),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate900,
                    ),
                  ),
                  if (from < p.minMrp) ...[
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
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _images(Product p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecCard(
          title: 'Images',
          icon: Icons.image_outlined,
          child: p.imageCount == 0
              ? const Text(
                  'No images uploaded for this product.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                )
              : Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < p.images.length; i++)
                      Stack(
                        children: [
                          ProductImagePlaceholder(
                            size: 88,
                            url: p.images[i].url,
                          ),
                          if (p.images[i].primary)
                            Positioned(
                              left: 4,
                              top: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Primary',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _basicInfo(Product p) {
    final cat = p.parentCategory == null
        ? p.category
        : '${p.parentCategory} / ${p.category}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecCard(
          title: 'Basic Information',
          icon: Icons.info_outline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _kv('Product Name', p.name),
              _kv('Category', cat),
              _kv('Brand', p.brand),
              _kv(
                'Pricing Type',
                p.pricingType == 'MRP' ? 'MRP Product' : 'None MRP Product',
              ),
              _kv('Origin', _dash(p.origin)),
              _kv('Slug', p.slug),
              _label('Search Keywords'),
              const SizedBox(height: 4),
              if (p.keywords.isEmpty)
                const Text('-')
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final k in p.keywords) TkBadge(k)],
                ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 12),
              const Text(
                'Invoice & label details',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate700,
                ),
              ),
              const SizedBox(height: 10),
              _kv('HSN Code', _dash(p.hsnCode)),
              _kv(
                'Net Weight',
                p.netWeight.isEmpty ? '-' : '${p.netWeight} gms',
              ),
              _kv('Country of Origin', _dash(p.origin)),
              _kv('GST Slab', _dash(p.gstSlab)),
              _kv('Return Window', '${p.returnDays} days'),
              _kv('Manufacturer', _dash(p.manufacturer)),
              _kv('Manufacturer Address', _dash(p.manufacturerAddress)),
              _kv('Packer', _dash(p.packer)),
              _kv('Packer Address', _dash(p.packerAddress)),
              _kv('Short Description', _dash(p.shortDescription)),
              _kv('Description', _dash(p.description)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _variants(Product p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecTitle('Variants', Icons.layers_outlined),
        if (p.variants.isEmpty)
          const TkCard(
            child: Text(
              'No variants found for this product.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          )
        else
          for (var i = 0; i < p.variants.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _variantCard(p.variants[i], i),
            ),
      ],
    );
  }

  Widget _variantCard(ProductVariant v, int i) {
    final d = v.discountPercent;
    final selected = i == _variantIndex;
    return GestureDetector(
      onTap: () => setState(() => _variantIndex = i),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFEDF2F7),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    v.sku,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate900,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: AppColors.primary,
                  ),
                const SizedBox(width: 6),
                TkBadge(
                  v.active ? 'Active' : 'Inactive',
                  color: v.active ? AppColors.success : AppColors.slate500,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in v.attributes.entries)
                  TkBadge('${e.key}: ${e.value}', color: AppColors.attributes),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.slateBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderHeader),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _mini('MRP', rupee(v.mrp)),
                      _mini(
                        'Sale Price',
                        v.salePrice == null ? '-' : rupee(v.salePrice!),
                      ),
                      _mini(
                        'Discount',
                        d == null
                            ? '-'
                            : '${d.toStringAsFixed(d == d.roundToDouble() ? 0 : 1)}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _mini('Price', rupee(v.sellingPrice)),
                      _mini(
                        'Stock',
                        v.stock > 0 ? '${v.stock} units' : 'Out of stock',
                        color: v.stock > 0
                            ? AppColors.slate900
                            : AppColors.danger,
                      ),
                      const Expanded(child: SizedBox()),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mini(String k, String v, {Color color = AppColors.slate900}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            k.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 0.4,
              color: Color(0xFF94A3B8),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            v,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakup(Product p, int idx, double gst) {
    final v = p.variants[idx];
    return PriceBreakupCard(
      title: 'Price breakup - ${v.sku}',
      mrp: v.sellingPrice,
      gstPercent: gst,
    );
  }

  Widget _reviews(Product p) {
    final total = p.reviews.length;
    final approved = p.reviews.where((r) => r.approved).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecCard(
          title: 'Reviews',
          icon: Icons.star_outline,
          child: total == 0
              ? const Text(
                  'No reviews yet.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.averageRating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '$approved approved of $total',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            children: [
                              for (var s = 5; s >= 1; s--)
                                _starBar(p, s, approved),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    for (final r in p.reviews) _reviewTile(r),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _starBar(Product p, int star, int approved) {
    final count = p.reviews.where((r) => r.approved && r.rating == star).length;
    final pct = approved == 0 ? 0.0 : count / approved;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text('$star\u2605', style: const TextStyle(fontSize: 12)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.warning,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewTile(ProductReview r) {
    final stars = '${'\u2605' * r.rating}${'\u2606' * (5 - r.rating)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Customer',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(width: 8),
              Text(
                stars,
                style: const TextStyle(color: AppColors.warning, fontSize: 13),
              ),
              const Spacer(),
              Text(
                r.date,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            children: [
              if (r.verified)
                const TkBadge('Verified Purchase', color: AppColors.info),
              TkBadge(
                r.approved ? 'Approved' : 'Pending',
                color: r.approved ? AppColors.success : AppColors.warning,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            r.comment,
            style: const TextStyle(fontSize: 13, color: AppColors.textBody),
          ),
        ],
      ),
    );
  }

  Widget _rejectionHistory(Product p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecTitle('Rejection History', Icons.history),
        if (p.rejections.isEmpty)
          const TkCard(
            child: Text(
              'This product has never been rejected.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          )
        else
          for (final r in p.rejections)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            r.reason,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TkBadge(
                          r.resolved ? 'Resolved' : 'Open',
                          color: r.resolved
                              ? AppColors.success
                              : AppColors.danger,
                        ),
                      ],
                    ),
                    if (r.details != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        r.details!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'Type: ${_cap(r.type)} \u00B7 Rejected ${r.rejectedAt} by ${r.rejectedBy}'
                      '${r.resolvedAt == null ? '' : ' \u00B7 Resolved ${r.resolvedAt}'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _status(Product p) {
    final label = p.status == ProductStatus.active
        ? 'Approved'
        : (p.status == ProductStatus.pending ? 'Pending Approval' : 'Rejected');
    final color = p.status == ProductStatus.active
        ? AppColors.success
        : (p.status == ProductStatus.pending
              ? AppColors.warning
              : AppColors.danger);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SecCard(
          title: 'Status',
          icon: Icons.verified_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Approval Status'),
              const SizedBox(height: 4),
              TkBadge(label, color: color),
              const SizedBox(height: 12),
              _kv('Approved By', _dash(p.approvedBy)),
              _kv('Created', _dash(p.createdAt)),
              _kv('Last Updated', _dash(p.updatedAt)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SecCard(
          title: 'Flags & Visibility',
          icon: Icons.flag_outlined,
          child: Column(
            children: [
              _flag('30 mins Delivery', p.isQuick),
              _flag('Trending', p.id == '101' || p.id == '103'),
              _flag('Latest', p.status == ProductStatus.pending),
            ],
          ),
        ),
      ],
    );
  }

  Widget _flag(String label, bool on) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          TkBadge(
            on ? 'On' : 'Off',
            color: on ? AppColors.success : AppColors.slate500,
          ),
        ],
      ),
    );
  }

  Widget _label(String t) => Text(
    t.toUpperCase(),
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.5,
      color: Color(0xFF94A3B8),
    ),
  );

  Widget _kv(String k, String v) {
    final long = v.length > 28;
    final value = Text(
      v,
      textAlign: long ? TextAlign.left : TextAlign.right,
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: AppColors.slate900,
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEEF2F7))),
      ),
      child: long
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_label(k), const SizedBox(height: 4), value],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: _label(k)),
                const SizedBox(width: 12),
                Expanded(flex: 5, child: value),
              ],
            ),
    );
  }

  String _dash(String s) => s.isEmpty ? '-' : s;

  String _cap(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

/// Section card with the web panel's grey title strip (icon + title).
class _SecCard extends StatelessWidget {
  const _SecCard({
    required this.title,
    required this.icon,
    required this.child,
  });
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDF2F7)),
        boxShadow: AppColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: const BoxDecoration(
              color: Color(0xFFF8F9FA),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE9ECEF), width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }
}

/// Title above a group of separate cards (variants, rejection history).
class _SecTitle extends StatelessWidget {
  const _SecTitle(this.text, this.icon);
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
          ),
        ],
      ),
    );
  }
}
