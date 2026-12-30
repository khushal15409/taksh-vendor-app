import 'package:dartz/dartz.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/typedef.dart';
import '../../domain/entities/kpi_dashboard.dart';
import '../datasources/kpi_remote_datasource.dart';

/// The KPI Dashboard call, with every failure turned into a [Failure] (same pattern as the other repositories).
class KpiRepository {
  const KpiRepository(this._remote);
  final KpiRemoteDataSource _remote;

  ResultFuture<KpiDashboard> fetch() async {
    try {
      return Right(await _remote.fetch());
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } on RequestTimeoutException catch (e) {
      return Left(NetworkFailure(e.message));
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } on AppException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (_) {
      return const Left(ServerFailure('Something went wrong. Please try again.'));
    }
  }
}
