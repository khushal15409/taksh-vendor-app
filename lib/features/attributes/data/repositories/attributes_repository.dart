import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/product_attribute.dart';
import '../datasources/attributes_remote_datasource.dart';

/// Attribute calls, with every failure turned into a [Failure] (same pattern as the other repositories).
class AttributesRepository {
  const AttributesRepository(this._remote);
  final AttributesRemoteDataSource _remote;

  ResultFuture<AttributesPageData> list({String search = '', bool descending = false, int page = 1}) =>
      _guard(() => _remote.list(search: search, descending: descending, page: page));

  ResultFuture<AttributeFormData> form({Object? id}) => _guard(() => _remote.form(id: id));

  /// The server's message on success.
  ResultFuture<String> save(AttributeDraft draft, {Object? id}) => _guard(() => _remote.save(draft, id: id));

  ResultFuture<String> delete(Object id) => _guard(() => _remote.delete(id));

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
