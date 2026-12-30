import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/wallet_entry.dart';
import '../datasources/wallet_remote_datasource.dart';

/// Wallet calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class WalletRepository {
  const WalletRepository(this._remote);
  final WalletRemoteDataSource _remote;

  ResultFuture<WalletPageData> list(WalletList list, WalletFilter filter, {int page = 1}) =>
      _guard(() => _remote.list(list, filter, page: page));

  ResultFuture<String> withdraw(String amount, String note) => _guard(() => _remote.withdraw(amount, note));

  ResultFuture<String> receiptLink(int orderId) => _guard(() => _remote.receiptLink(orderId));

  ResultFuture<String> taxLink(String month, {required bool excel}) =>
      _guard(() => _remote.taxLink(month, excel: excel));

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
      // The field's own message says what is wrong ("You can ask for up to ..."); the general one does not.
      return Left(ValidationFailure(e.fieldErrors.values.firstOrNull ?? e.message, e.fieldErrors));
    } on AppException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(ServerFailure('Something went wrong. Please try again.'));
    }
  }
}
