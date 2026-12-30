import 'package:get_it/get_it.dart';

import '../data/datasources/inventory_remote_datasource.dart';
import '../data/datasources/supplies_remote_datasource.dart';
import '../data/repositories/inventory_repository.dart';
import '../data/repositories/supplies_repository.dart';
import '../presentation/bloc/inventory_cubit.dart';
import '../presentation/bloc/supplies_cubit.dart';

void registerInventory(GetIt sl) {
  sl
    ..registerLazySingleton(() => InventoryRemoteDataSource(sl()))
    ..registerLazySingleton(() => InventoryRepository(sl()))
    ..registerFactory(() => InventoryCubit(sl()))
    ..registerLazySingleton(() => SuppliesRemoteDataSource(sl()))
    ..registerLazySingleton(() => SuppliesRepository(sl()))
    ..registerFactory(() => SuppliesCubit(sl()));
}
