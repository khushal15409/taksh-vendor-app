import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/product_review.dart';
import '../datasources/reviews_remote_datasource.dart';

/// Review calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class ReviewsRepository {
  const ReviewsRepository(this._remote);
  final ReviewsRemoteDataSource _remote;

  ResultFuture<ReviewedProductsPage> products({int page = 1}) => _guard(() => _remote.products(page: page));

  ResultFuture<ProductReviews> reviewsOf(int productId) => _guard(() => _remote.reviewsOf(productId));

  ResultFuture<T> _guard<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on RequestTimeoutException catch (e) {
      return Left(NetworkFailure(e.message));
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on AppException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(ServerFailure('Something went wrong. Please try again.'));
    }
  }
}
