import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/sub_user.dart';
import '../datasources/sub_users_remote_datasource.dart';

/// Sub user calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class SubUsersRepository {
  SubUsersRepository(this._remote);
  final SubUsersRemoteDataSource _remote;

  final _changes = StreamController<void>.broadcast();

  /// The form saved someone, so an open list is out of date.
  Stream<void> get changes => _changes.stream;

  ResultFuture<SubUsersData> list() => _guard(_remote.list);

  ResultFuture<SubUserFormData> form(String? id) => _guard(() => _remote.form(id));

  ResultFuture<String> save(SubUserDraft draft, {String? id}) => _guard(() async {
        final message = await _remote.save(draft, id: id);
        _changes.add(null);
        return message;
      });

  ResultFuture<(SubUser, String)> setActive(int id, {required bool active}) => _guard(() => _remote.setActive(id, active: active));

  ResultFuture<String> remove(int id) => _guard(() => _remote.remove(id));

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
