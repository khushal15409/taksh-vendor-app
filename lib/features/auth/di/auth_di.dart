import 'package:get_it/get_it.dart';

import '../data/datasources/auth_local_datasource.dart';
import '../data/datasources/auth_remote_datasource.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/usecases/auth_usecases.dart';
import '../presentation/bloc/auth_bloc.dart';

/// Same conventions as taksh_e_commerce: data sources, repository and use cases are lazy
/// singletons. The AuthBloc is a singleton too (not a factory): the whole app, and the router
/// guard, share one sign-in state.
void registerAuth(GetIt sl) {
  sl
    ..registerLazySingleton<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl(sl()))
    ..registerLazySingleton<AuthLocalDataSource>(() => AuthLocalDataSourceImpl(sl()))
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(remote: sl(), local: sl()))
    ..registerLazySingleton(() => SendOtpToMobileUseCase(sl()))
    ..registerLazySingleton(() => SendOtpToEmailUseCase(sl()))
    ..registerLazySingleton(() => VerifyOtpUseCase(sl()))
    ..registerLazySingleton(() => RestoreSessionUseCase(sl()))
    ..registerLazySingleton(() => LogoutUseCase(sl()))
    ..registerLazySingleton(
      () => AuthBloc(
        sendOtpToMobile: sl(),
        sendOtpToEmail: sl(),
        verifyOtp: sl(),
        restoreSession: sl(),
        logout: sl(),
        sessionEvents: sl(),
      ),
    );
}
