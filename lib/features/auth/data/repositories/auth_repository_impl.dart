import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/vendor_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({required AuthRemoteDataSource remote, required AuthLocalDataSource local})
      : _remote = remote,
        _local = local;

  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  ResultFuture<String> sendOtpToMobile(String mobile, {bool isSalesman = false}) =>
      _guard(() => _remote.sendOtpToMobile(mobile, isSalesman: isSalesman));

  @override
  ResultFuture<String> sendOtpToEmail(String email, {bool isSalesman = false}) =>
      _guard(() => _remote.sendOtpToEmail(email, isSalesman: isSalesman));

  @override
  ResultFuture<VendorSession> verifyOtp({
    required String contact,
    required bool isEmail,
    required String otp,
    bool isSalesman = false,
  }) {
    return _guard<VendorSession>(() async {
      final result = await _remote.verifyOtp(contact: contact, isEmail: isEmail, otp: otp, isSalesman: isSalesman);
      await _local.saveLogin(result.token, result.session);
      return result.session;
    });
  }

  @override
  ResultFuture<VendorSession?> restoreSession() async {
    try {
      if (!await _local.hasToken()) return const Right(null);
    } catch (_) {
      return const Right(null);
    }

    try {
      final fresh = await _remote.fetchMe(isSalesman: await _isSalesman());
      await _local.saveSession(fresh);
      return Right(fresh);
    } on AuthException catch (e) {
      // The server says this login is over (token expired, account switched off, not approved).
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _local.clear();
        return const Right(null);
      }
      return Left(AuthFailure(e.message));
    } on AppException {
      // Offline or the server is down: keep working from the saved session.
      final cached = await _local.getSession();
      return Right(cached);
    } catch (_) {
      return Right(await _local.getSession());
    }
  }

  @override
  ResultVoid logout() async {
    try {
      await _remote.logout(isSalesman: await _isSalesman());
    } catch (_) {
      // Signing out on this phone must work even without a network.
    }
    try {
      await _local.clear();
    } catch (e) {
      return const Left(ServerFailure('Could not clear the saved login.'));
    }
    return const Right(null);
  }

  /// Which side the saved login belongs to; each has its own endpoints.
  Future<bool> _isSalesman() async => (await _local.getSession())?.isSalesman ?? false;

  ResultFuture<T> _guard<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on RequestTimeoutException catch (e) {
      return Left(NetworkFailure(e.message));
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on BadRequestException catch (e) {
      return Left(BadRequestFailure(e.message));
    } on AppException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(ServerFailure('Something went wrong. Please try again.'));
    }
  }
}
