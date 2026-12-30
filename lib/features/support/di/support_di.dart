import 'package:get_it/get_it.dart';

import '../data/datasources/support_remote_datasource.dart';
import '../data/repositories/support_repository.dart';
import '../presentation/bloc/ticket_cubit.dart';
import '../presentation/bloc/ticket_form_cubit.dart';
import '../presentation/bloc/tickets_cubit.dart';

void registerSupport(GetIt sl) {
  sl
    ..registerLazySingleton(() => SupportRemoteDataSource(sl()))
    ..registerLazySingleton(() => SupportRepository(sl()))
    ..registerFactory(() => TicketsCubit(sl()))
    ..registerFactoryParam<TicketFormCubit, String?, void>((orderId, _) => TicketFormCubit(sl(), orderId))
    ..registerFactoryParam<TicketCubit, String, void>((id, _) => TicketCubit(sl(), id));
}
