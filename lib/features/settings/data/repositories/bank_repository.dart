import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../domain/entities/bank_details.dart';
import '../datasources/bank_remote_datasource.dart';

/// Bank detail calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class BankRepository {
  const BankRepository(this._remote);
  final BankRemoteDataSource _remote;

  ResultFuture<BankDetails> get() => _guard(_remote.get);

  ResultFuture<VerificationResult> verify({required String account, required String ifsc, required String name}) =>
      _guard(() => _remote.verify(account: account, ifsc: ifsc, name: name));

  ResultFuture<String> save(Map<String, String> fields, PickedDoc? file) => _guard(() => _remote.save(fields, file));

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
