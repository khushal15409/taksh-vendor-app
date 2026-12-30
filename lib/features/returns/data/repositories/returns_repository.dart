import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/return_order.dart';
import '../datasources/returns_remote_datasource.dart';

/// Return order calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class ReturnsRepository {
  const ReturnsRepository(this._remote);
  final ReturnsRemoteDataSource _remote;

  ResultFuture<ReturnsPageData> list({
    required ReturnTab tab,
    String search = '',
    bool byCharge = false,
    int page = 1,
  }) =>
      _guard(() => _remote.list(tab: tab, search: search, byCharge: byCharge, page: page));

  ResultFuture<ReturnDetail> detail(Object id) => _guard(() => _remote.detail(id));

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
