import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/reviews_mock.dart';
import '../../domain/entities/product_review.dart';

const Color _starColor = Color(0xFFFBBF24);

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  String? expandedId;

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Product Reviews',
      route: AppRoutes.reviews,
      isRoot: true,
      showCatalogueSwitches: true,
      body: mockReviewedProducts.isEmpty
          ? const TkEmptyState(
              message: "No products with reviews\nYou don't have any products with reviews yet",
              icon: Icons.star_outline,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'View and manage reviews for your products',
                    style: TextStyle(fontSize: 13, color: AppColors.slate500),
                  ),
                ),
                for (final p in mockReviewedProducts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ProductReviewCard(
                      product: p,
                      expanded: expandedId == p.id,
                      onToggle: () => setState(() => expandedId = expandedId == p.id ? null : p.id),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars(this.rating, {this.size = 16});
  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final full = rating.floor();
    final half = rating - full >= 0.5;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            i < full ? Icons.star : (i == full && half ? Icons.star_half : Icons.star_border),
            size: size,
            color: i < full || (i == full && half) ? _starColor : AppColors.border,
          ),
      ],
    );
  }
}

class _ProductReviewCard extends StatelessWidget {
  const _ProductReviewCard({required this.product, required this.expanded, required this.onToggle});
  final ReviewedProduct product;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final count = product.reviewCount;
    return TkCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.slateBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSoft),
                    ),
                    child: const Icon(Icons.image_outlined, color: AppColors.border),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _Stars(product.avgRating),
                            const SizedBox(width: 6),
                            Text(product.avgRating.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate700)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('$count ${count == 1 ? 'review' : 'reviews'}',
                            style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                      ],
                    ),
                  ),
                  Icon(expanded ? Icons.expand_less : Icons.expand_more, color: AppColors.slate500),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Distribution(product: product),
                  const SizedBox(height: 14),
                  const Text('Customer reviews',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                  const SizedBox(height: 8),
                  for (final r in product.reviews) _ReviewTile(review: r),
                ],
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(onPressed: onToggle, child: const Text('View Reviews')),
              ),
            ),
        ],
      ),
    );
  }
}

class _Distribution extends StatelessWidget {
  const _Distribution({required this.product});
  final ReviewedProduct product;

  @override
  Widget build(BuildContext context) {
    final total = product.reviewCount == 0 ? 1 : product.reviewCount;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          children: [
            Text(product.avgRating.toStringAsFixed(1),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.slate900)),
            _Stars(product.avgRating, size: 14),
            const SizedBox(height: 2),
            Text('${product.reviewCount} total', style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              for (var star = 5; star >= 1; star--)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Text('$star', style: const TextStyle(fontSize: 12, color: AppColors.slate700)),
                      const Icon(Icons.star, size: 12, color: _starColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: product.countFor(star) / total,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation<Color>(_starColor),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 24,
                        child: Text('${product.countFor(star)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});
  final Review review;

  @override
  Widget build(BuildContext context) {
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
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primarySoft,
                child: Text(review.author.substring(0, 1),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(review.author,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900)),
              ),
              Text(review.date, style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
            ],
          ),
          const SizedBox(height: 6),
          _Stars(review.rating.toDouble(), size: 14),
          const SizedBox(height: 6),
          Text(review.comment, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.slate700)),
        ],
      ),
    );
  }
}
