import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../../auth/domain/entities/registration.dart';
import '../../domain/entities/business_profile.dart';
import '../datasources/settings_remote_datasource.dart';

/// Settings calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class SettingsRepository {
  const SettingsRepository(this._remote);
  final SettingsRemoteDataSource _remote;

  ResultFuture<BusinessProfile> get() => _guard(_remote.get);

  ResultFuture<BusinessCheck> checkGst(String gstin) => _guard(() => _remote.checkGst(gstin));

  ResultFuture<BusinessCheck> checkNonGst(Map<String, String> form) => _guard(() => _remote.checkNonGst(form));

  ResultFuture<VerificationResult> verifyPan(String pan) => _guard(() => _remote.verifyPan(pan));

  ResultFuture<String> saveGst(Map<String, String> fields, Map<String, PickedDoc> files) =>
      _guard(() => _remote.saveGst(fields, files));

  ResultFuture<String> savePan(Map<String, String> fields, Map<String, PickedDoc> files) =>
      _guard(() => _remote.savePan(fields, files));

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
