import 'package:get_it/get_it.dart';

import '../../auth/data/datasources/registration_remote_datasource.dart';
import '../../auth/data/repositories/registration_repository_impl.dart';
import '../../auth/domain/usecases/registration_usecases.dart';
import '../../auth/presentation/bloc/registration_cubit.dart';
import '../data/provider_repository.dart';
import '../data/salesman_repository.dart';
import '../presentation/bloc/load_cubit.dart';
import '../presentation/bloc/providers_cubit.dart';

/// The repository is a lazy singleton; the cubits are factories (a fresh one per visit).
void registerSalesman(GetIt sl) {
  sl
    ..registerLazySingleton(() => SalesmanRepository(sl()))
    ..registerFactory(() => LoadCubit(sl<SalesmanRepository>().dashboard))
    ..registerFactory(() => LoadCubit(sl<SalesmanRepository>().vendors))
    ..registerFactoryParam<LoadCubit<SalesmanVendor>, String, void>(
      (id, _) => LoadCubit(() => sl<SalesmanRepository>().vendor(id)),
    )
    ..registerLazySingleton(() => ProviderRepository(sl()))
    ..registerFactory(() => ProvidersCubit(sl()))
    ..registerFactoryParam<LoadCubit<ServiceProviderDetail>, String, void>(
      (id, _) => LoadCubit(() => sl<ProviderRepository>().provider(id)),
    )
    // Without an id the form adds a provider.
    ..registerFactoryParam<LoadCubit<ProviderFormData>, String?, void>(
      (id, _) => LoadCubit(() => sl<ProviderRepository>().formData(id)),
    )
    // "Add vendor" is the registration form, saved as the salesman.
    ..registerFactory(instanceName: 'salesman', () {
      final repo = RegistrationRepositoryImpl(RegistrationRemoteDataSourceImpl(sl(), salesman: true));
      return RegistrationCubit(
        getStates: GetStatesUseCase(repo),
        checkGst: CheckGstUseCase(repo),
        checkNonGst: CheckNonGstUseCase(repo),
        verifyPan: VerifyPanUseCase(repo),
        verifyBank: VerifyBankUseCase(repo),
        submit: SubmitRegistrationUseCase(repo),
      );
    });
}
