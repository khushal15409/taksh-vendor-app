import 'package:get_it/get_it.dart';

import '../data/datasources/bank_remote_datasource.dart';
import '../data/repositories/bank_repository.dart';
import '../presentation/bloc/bank_cubit.dart';

void registerBank(GetIt sl) {
  sl
    ..registerLazySingleton(() => BankRemoteDataSource(sl()))
    ..registerLazySingleton(() => BankRepository(sl()))
    ..registerFactory(() => BankCubit(sl()));
}
