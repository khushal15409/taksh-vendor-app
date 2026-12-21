class Review {
  const Review({
    required this.author,
    required this.rating,
    required this.date,
    required this.comment,
  });
  final String author;
  final int rating;
  final String date;
  final String comment;
}

class ReviewedProduct {
  const ReviewedProduct({
    required this.id,
    required this.name,
    required this.avgRating,
    required this.reviews,
  });
  final String id;
  final String name;
  final double avgRating;
  final List<Review> reviews;

  int get reviewCount => reviews.length;

  /// Number of reviews with exactly [star] stars.
  int countFor(int star) => reviews.where((r) => r.rating == star).length;
}
