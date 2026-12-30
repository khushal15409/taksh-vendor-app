import 'package:get_it/get_it.dart';

import '../data/datasources/attributes_remote_datasource.dart';
import '../data/repositories/attributes_repository.dart';
import '../presentation/bloc/attributes_cubit.dart';

void registerAttributes(GetIt sl) {
  sl
    ..registerLazySingleton(() => AttributesRemoteDataSource(sl()))
    ..registerLazySingleton(() => AttributesRepository(sl()))
    ..registerFactory(() => AttributesCubit(sl()));
}
