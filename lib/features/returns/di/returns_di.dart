import 'package:get_it/get_it.dart';

import '../data/datasources/returns_remote_datasource.dart';
import '../data/repositories/returns_repository.dart';
import '../presentation/bloc/returns_cubit.dart';

void registerReturns(GetIt sl) {
  sl
    ..registerLazySingleton(() => ReturnsRemoteDataSource(sl()))
    ..registerLazySingleton(() => ReturnsRepository(sl()))
    ..registerFactory(() => ReturnsCubit(sl()));
}
