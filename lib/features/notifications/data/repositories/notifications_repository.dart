import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/vendor_notification.dart';
import '../datasources/notifications_remote_datasource.dart';

/// Notification calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class NotificationsRepository {
  const NotificationsRepository(this._remote);
  final NotificationsRemoteDataSource _remote;

  ResultFuture<NotificationsPageData> list({
    required NotificationFilter filter,
    String search = '',
    bool oldestFirst = false,
    int page = 1,
  }) =>
      _guard(() => _remote.list(filter: filter, search: search, oldestFirst: oldestFirst, page: page));

  ResultFuture<int> unreadCount() => _guard(_remote.unreadCount);

  ResultFuture<NotificationCounts> markRead(int id) => _guard(() => _remote.markRead(id));

  ResultFuture<(NotificationCounts, String)> markAllRead() => _guard(_remote.markAllRead);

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
