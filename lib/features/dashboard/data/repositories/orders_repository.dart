import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../../orders/domain/entities/order.dart';
import '../../domain/entities/vendor_order.dart';
import '../datasources/orders_remote_datasource.dart';

/// Order management calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class OrdersRepository {
  const OrdersRepository(this._remote);
  final OrdersRemoteDataSource _remote;

  ResultFuture<Map<OrderStatus, int>> counts({String delivery = 'all'}) => _guard(() => _remote.counts(delivery: delivery));

  ResultFuture<OrdersPage> list({
    required OrderStatus status,
    String search = '',
    int page = 1,
    String delivery = 'all',
    String date = '',
    String sort = '',
  }) =>
      _guard(() => _remote.list(status: status, search: search, page: page, delivery: delivery, date: date, sort: sort));

  ResultFuture<OrdersPage> listByKey({required String status, String search = '', int page = 1, String delivery = 'all'}) =>
      _guard(() => _remote.listByKey(status: status, search: search, page: page, delivery: delivery));

  ResultFuture<OrderCounts> fullCounts({String delivery = 'all'}) => _guard(() => _remote.fullCounts(delivery: delivery));

  ResultFuture<String> labelLink(Object id) => _guard(() => _remote.labelLink(id));

  ResultFuture<OrderEntity> detail(Object id) => _guard(() => _remote.detail(id));

  ResultVoid accept(Object id) => _guard(() => _remote.accept(id));

  ResultVoid reject(Object id) => _guard(() => _remote.reject(id));

  ResultVoid uploadImages(Object id, List<String> paths) => _guard(() => _remote.uploadImages(id, paths));

  ResultVoid assignQr(Object id, String qr) => _guard(() => _remote.assignQr(id, qr));

  ResultVoid readyToShip(Object id) => _guard(() => _remote.readyToShip(id));

  ResultFuture<T> _guard<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on RequestTimeoutException catch (e) {
      return Left(NetworkFailure(e.message));
    } on ValidationException catch (e) {
      return Left(ValidationFailure(e.message, e.fieldErrors));
    } on BadRequestException catch (e) {
      return Left(BadRequestFailure(e.message));
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on AppException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(ServerFailure('Something went wrong. Please try again.'));
    }
  }
}
