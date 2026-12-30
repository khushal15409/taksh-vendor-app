import 'package:get_it/get_it.dart';

import '../data/datasources/wallet_remote_datasource.dart';
import '../data/repositories/wallet_repository.dart';
import '../presentation/bloc/wallet_cubit.dart';

void registerWallet(GetIt sl) {
  sl
    ..registerLazySingleton(() => WalletRemoteDataSource(sl()))
    ..registerLazySingleton(() => WalletRepository(sl()))
    ..registerFactory(() => WalletCubit(sl()));
}
