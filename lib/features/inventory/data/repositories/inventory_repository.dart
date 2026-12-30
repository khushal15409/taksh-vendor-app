import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/inventory_item.dart';
import '../datasources/inventory_remote_datasource.dart';

/// Inventory calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class InventoryRepository {
  const InventoryRepository(this._remote);
  final InventoryRemoteDataSource _remote;

  ResultFuture<InventoryPageData> list({String search = '', StockStatus? status, String? sort, int page = 1}) async {
    try {
      return Right(await _remote.list(search: search, status: status, sort: sort, page: page));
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
