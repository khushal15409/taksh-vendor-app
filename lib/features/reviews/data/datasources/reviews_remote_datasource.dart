import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/product_review.dart';

class ReviewsRemoteDataSource {
  const ReviewsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<ReviewedProductsPage> products({int page = 1}) async {
    final data = _data((await _api.get(ApiConstants.reviews, query: {'page': page})).data);
    final pg = data['pagination'] is Map ? data['pagination'] as Map : const {};
    return ReviewedProductsPage(
      products: [
        for (final p in _rows(data['products']))
          ReviewedProduct(
            id: _int(p['id']),
            name: '${p['name'] ?? ''}',
            image: p['image'] as String?,
            avgRating: _double(p['avg_rating']),
            reviewCount: _int(p['review_count']),
          ),
      ],
      page: (pg['current_page'] as num?)?.toInt() ?? page,
      lastPage: (pg['last_page'] as num?)?.toInt() ?? 1,
    );
  }

  Future<ProductReviews> reviewsOf(int productId) async {
    final data = _data((await _api.get(ApiConstants.reviewsOf(productId))).data);
    return ProductReviews(
      avgRating: _double(data['avg_rating']),
      total: _int(data['total_reviews']),
      countByStar: {for (final r in _rows(data['rating_counts'])) _int(r['star']): _int(r['count'])},
      reviews: [
        for (final r in _rows(data['reviews']))
          Review(
            author: '${r['user_name'] ?? 'Customer'}',
            rating: _int(r['rating']),
            date: '${r['date'] ?? ''}',
            comment: '${r['comment'] ?? ''}',
          ),
      ],
    );
  }

  Map<dynamic, dynamic> _data(Object? body) {
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw ServerException(
        body is Map && body['success'] != true
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
    }
    return body['data'] as Map;
  }

  Iterable<Map<dynamic, dynamic>> _rows(Object? v) => v is List ? v.whereType<Map<dynamic, dynamic>>() : const [];
  int _int(Object? v) => (v as num?)?.toInt() ?? 0;
  double _double(Object? v) => (v as num?)?.toDouble() ?? 0;
}
