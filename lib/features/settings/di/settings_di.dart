import 'package:get_it/get_it.dart';

import '../data/datasources/settings_remote_datasource.dart';
import '../data/repositories/settings_repository.dart';
import '../presentation/bloc/settings_cubit.dart';

void registerSettings(GetIt sl) {
  sl
    ..registerLazySingleton(() => SettingsRemoteDataSource(sl()))
    ..registerLazySingleton(() => SettingsRepository(sl()))
    ..registerFactory(() => SettingsCubit(sl()));
}
