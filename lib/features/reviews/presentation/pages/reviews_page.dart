import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/product_review.dart';
import '../bloc/reviews_cubit.dart';

const Color _starColor = Color(0xFFFBBF24);

/// What customers wrote: the same page as the vendor web panel's Product Reviews, live from the API.
class ReviewsPage extends StatelessWidget {
  const ReviewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ReviewsCubit>()..refresh(),
      child: const _ReviewsView(),
    );
  }
}

class _ReviewsView extends StatefulWidget {
  const _ReviewsView();

  @override
  State<_ReviewsView> createState() => _ReviewsViewState();
}

class _ReviewsViewState extends State<_ReviewsView> {
  final _scroll = ScrollController();

  ReviewsCubit get _cubit => context.read<ReviewsCubit>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _cubit.loadMore();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Product Reviews',
      route: AppRoutes.reviews,
      isRoot: true,
      body: BlocBuilder<ReviewsCubit, ReviewsState>(
        builder: (context, s) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _cubit.refresh,
          child: ListView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: _rows(s),
          ),
        ),
      ),
    );
  }

  List<Widget> _rows(ReviewsState s) {
    if (s.loading && s.products.isEmpty) return const [_Spinner()];
    if (s.error != null) return [_Problem(message: s.error!, onRetry: _cubit.refresh)];
    if (s.products.isEmpty) {
      return const [
        TkEmptyState(
          message: "No products with reviews\nYou don't have any products with reviews yet",
          icon: Icons.star_outline,
        ),
      ];
    }
    return [
      for (final p in s.products)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _ProductReviewCard(
            product: p,
            expanded: s.openId == p.id,
            reviews: s.opened,
            error: s.openError,
            onToggle: () => _cubit.toggle(p.id),
            onRetry: () => _cubit.open(p.id),
          ),
        ),
      if (s.loadingMore)
        const _Spinner()
      // A short list cannot scroll, so the next page also has a button.
      else if (s.hasMore)
        Center(child: TextButton(onPressed: _cubit.loadMore, child: const Text('Load more'))),
    ];
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Column(
            children: [
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.slate500)),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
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
  const _ProductReviewCard({
    required this.product,
    required this.expanded,
    required this.onToggle,
    required this.onRetry,
    this.reviews,
    this.error,
  });
  final ReviewedProduct product;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onRetry;

  /// Of the open product; both null while they load.
  final ProductReviews? reviews;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final count = product.reviewCount;
    final opened = reviews;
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
                  OrderThumb(url: product.image, size: 56),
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
              child: opened == null
                  ? (error == null ? const _Spinner() : _Problem(message: error!, onRetry: onRetry))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Distribution(reviews: opened),
                        const SizedBox(height: 14),
                        Text('All Reviews (${opened.total})',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                        const SizedBox(height: 8),
                        for (final r in opened.reviews) _ReviewTile(review: r),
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
  const _Distribution({required this.reviews});
  final ProductReviews reviews;

  @override
  Widget build(BuildContext context) {
    final total = reviews.total == 0 ? 1 : reviews.total;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          children: [
            Text(reviews.avgRating.toStringAsFixed(1),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.slate900)),
            _Stars(reviews.avgRating, size: 14),
            const SizedBox(height: 2),
            Text('${reviews.total} total', style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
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
                            value: (reviews.countByStar[star] ?? 0) / total,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation<Color>(_starColor),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 24,
                        child: Text('${(reviews.countByStar[star] ?? 0)}',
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
                child: Text(review.author.isEmpty ? 'C' : review.author[0],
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
          if (review.comment.trim().isEmpty)
            const Text('No comment provided',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.slate500))
          else
            Text(review.comment, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.slate700)),
        ],
      ),
    );
  }
}
