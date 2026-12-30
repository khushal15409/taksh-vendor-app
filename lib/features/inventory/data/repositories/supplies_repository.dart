import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/supply.dart';
import '../datasources/supplies_remote_datasource.dart';

/// Supplies calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class SuppliesRepository {
  const SuppliesRepository(this._remote);
  final SuppliesRemoteDataSource _remote;

  ResultFuture<SupplyRequestsPage> requests({
    required SupplyStage stage,
    String search = '',
    DateTime? from,
    DateTime? to,
    int page = 1,
  }) =>
      _guard(() => _remote.requests(stage: stage, search: search, from: from, to: to, page: page));

  ResultFuture<SupplyStockPage> stock({int page = 1}) => _guard(() => _remote.stock(page: page));

  ResultFuture<String> send({required List<NewSupplyLine> lines, String? slipPath}) =>
      _guard(() => _remote.send(lines: lines, slipPath: slipPath));

  ResultFuture<String> markReceived(int id) => _guard(() => _remote.markReceived(id));

  ResultFuture<String> addMessage(int id, String text) => _guard(() => _remote.addMessage(id, text));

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
