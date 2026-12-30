import 'package:get_it/get_it.dart';

import '../data/datasources/kpi_remote_datasource.dart';
import '../data/datasources/orders_remote_datasource.dart';
import '../data/repositories/kpi_repository.dart';
import '../data/repositories/orders_repository.dart';
import '../../orders/presentation/bloc/orders_list_cubit.dart';
import '../presentation/bloc/kpi_cubit.dart';
import '../presentation/bloc/orders_cubit.dart';

/// Data source and repository are lazy singletons; the cubit is a factory (a fresh one per dashboard visit).
void registerDashboard(GetIt sl) {
  sl
    ..registerLazySingleton(() => OrdersRemoteDataSource(sl()))
    ..registerLazySingleton(() => OrdersRepository(sl()))
    ..registerFactory(() => OrdersCubit(sl()))
    ..registerFactory(() => OrdersListCubit(sl()))
    ..registerLazySingleton(() => KpiRemoteDataSource(sl()))
    ..registerLazySingleton(() => KpiRepository(sl()))
    ..registerFactory(() => KpiCubit(sl()));
}
