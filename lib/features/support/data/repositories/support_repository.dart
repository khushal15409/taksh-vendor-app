import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../../auth/domain/entities/registration.dart' show PickedDoc;
import '../../domain/entities/ticket.dart';
import '../datasources/support_remote_datasource.dart';

/// Support ticket calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class SupportRepository {
  SupportRepository(this._remote);
  final SupportRemoteDataSource _remote;

  final _changes = StreamController<void>.broadcast();

  /// A ticket was raised, answered or closed, so an open list is out of date.
  Stream<void> get changes => _changes.stream;

  ResultFuture<TicketsPageData> list({
    required TicketFilter filter,
    String search = '',
    String category = '',
    int page = 1,
  }) =>
      _guard(() => _remote.list(filter: filter, search: search, category: category, page: page));

  ResultFuture<TicketFormOptions> options(String? orderId) => _guard(() => _remote.options(orderId));

  ResultFuture<TicketDetail> detail(Object id) => _guard(() => _remote.detail(id));

  ResultFuture<(int, String)> create(Map<String, String> fields, PickedDoc? file) =>
      _guard(() => _changed(_remote.create(fields, file)));

  ResultFuture<(TicketDetail, String)> reply(Object id, String message, PickedDoc? file) =>
      _guard(() => _changed(_remote.reply(id, message, file)));

  ResultFuture<(TicketDetail, String)> close(Object id) => _guard(() => _changed(_remote.close(id)));

  Future<T> _changed<T>(Future<T> call) async {
    final r = await call;
    _changes.add(null);
    return r;
  }

  ResultFuture<T> _guard<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on RequestTimeoutException catch (e) {
      return Left(NetworkFailure(e.message));
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on ValidationException catch (e) {
      return Left(ValidationFailure(e.message, e.fieldErrors));
    } on AppException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(ServerFailure('Something went wrong. Please try again.'));
    }
  }
}
