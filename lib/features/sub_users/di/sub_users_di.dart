import 'package:get_it/get_it.dart';

import '../data/datasources/sub_users_remote_datasource.dart';
import '../data/repositories/sub_users_repository.dart';
import '../presentation/bloc/sub_user_form_cubit.dart';
import '../presentation/bloc/sub_users_cubit.dart';

void registerSubUsers(GetIt sl) {
  sl
    ..registerLazySingleton(() => SubUsersRemoteDataSource(sl()))
    ..registerLazySingleton(() => SubUsersRepository(sl()))
    ..registerFactory(() => SubUsersCubit(sl()))
    ..registerFactoryParam<SubUserFormCubit, String?, void>((id, _) => SubUserFormCubit(sl(), id));
}
