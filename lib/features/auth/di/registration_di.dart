import 'package:get_it/get_it.dart';

import '../data/datasources/registration_remote_datasource.dart';
import '../data/repositories/registration_repository_impl.dart';
import '../domain/repositories/registration_repository.dart';
import '../domain/usecases/registration_usecases.dart';
import '../presentation/bloc/registration_cubit.dart';

/// Data source, repository and use cases are lazy singletons; the cubit is a factory
/// (a fresh wizard each time the registration page opens).
void registerRegistration(GetIt sl) {
  sl
    ..registerLazySingleton<RegistrationRemoteDataSource>(() => RegistrationRemoteDataSourceImpl(sl()))
    ..registerLazySingleton<RegistrationRepository>(() => RegistrationRepositoryImpl(sl()))
    ..registerLazySingleton(() => GetStatesUseCase(sl()))
    ..registerLazySingleton(() => CheckGstUseCase(sl()))
    ..registerLazySingleton(() => CheckNonGstUseCase(sl()))
    ..registerLazySingleton(() => VerifyPanUseCase(sl()))
    ..registerLazySingleton(() => VerifyBankUseCase(sl()))
    ..registerLazySingleton(() => SubmitRegistrationUseCase(sl()))
    ..registerFactory(
      () => RegistrationCubit(
        getStates: sl(),
        checkGst: sl(),
        checkNonGst: sl(),
        verifyPan: sl(),
        verifyBank: sl(),
        submit: sl(),
      ),
    );
}
