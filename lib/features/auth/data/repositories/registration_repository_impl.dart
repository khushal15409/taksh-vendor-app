import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/registration.dart';
import '../../domain/repositories/registration_repository.dart';
import '../datasources/registration_remote_datasource.dart';

class RegistrationRepositoryImpl implements RegistrationRepository {
  const RegistrationRepositoryImpl(this._remote);
  final RegistrationRemoteDataSource _remote;

  @override
  ResultFuture<List<String>> getStates() => _guard(_remote.getStates);

  @override
  ResultFuture<BusinessCheck> checkGst(String gstin) => _guard(() => _remote.checkGst(gstin));

  @override
  ResultFuture<BusinessCheck> checkNonGst(Map<String, String> form) => _guard(() => _remote.checkNonGst(form));

  @override
  ResultFuture<VerificationResult> verifyPan(String pan) => _guard(() => _remote.verifyPan(pan));

  @override
  ResultFuture<VerificationResult> verifyBank({required String account, required String ifsc, required String name}) =>
      _guard(() => _remote.verifyBank(account: account, ifsc: ifsc, name: name));

  @override
  ResultFuture<String> submit(RegistrationSubmission submission) => _guard(() => _remote.submit(submission));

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
