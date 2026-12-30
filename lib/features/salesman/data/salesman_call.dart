import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/error/exceptions.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/typedef.dart';

/// Runs one of the salesman's calls and reads its answer; every failure becomes a [Failure].
/// [enveloped] is false for the verify endpoints, which answer without success / data.
ResultFuture<T> salesmanCall<T>(
  Future<Response<dynamic>> Function() call,
  T Function(Map<dynamic, dynamic> body) read, {
  bool enveloped = true,
}) async {
  try {
    final body = (await call()).data;
    if (body is! Map || (enveloped && (body['success'] != true || body['data'] is! Map && body['data'] is! List))) {
      throw const ServerException('Unexpected response from the server.');
    }
    return Right(read(body));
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
