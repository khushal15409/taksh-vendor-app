class Review {
  const Review({required this.author, required this.rating, required this.date, required this.comment});

  /// Always "Customer": who wrote it is not shared with the vendor.
  final String author;
  final int rating;
  final String date;
  final String comment;
}

/// A product that has reviews, as the list shows it.
class ReviewedProduct {
  const ReviewedProduct({
    required this.id,
    required this.name,
    required this.avgRating,
    required this.reviewCount,
    this.image,
  });
  final int id;
  final String name;
  final String? image;
  final double avgRating;
  final int reviewCount;
}

/// What an opened product shows.
class ProductReviews {
  const ProductReviews({
    required this.avgRating,
    required this.total,
    required this.countByStar,
    required this.reviews,
  });
  final double avgRating;
  final int total;

  /// Number of reviews with exactly that many stars.
  final Map<int, int> countByStar;
  final List<Review> reviews;
}

class ReviewedProductsPage {
  const ReviewedProductsPage({required this.products, required this.page, required this.lastPage});
  final List<ReviewedProduct> products;
  final int page;
  final int lastPage;
}
