import 'package:get_it/get_it.dart';

import '../../auth/presentation/bloc/auth_bloc.dart';
import '../data/datasources/notifications_remote_datasource.dart';
import '../data/repositories/notifications_repository.dart';
import '../presentation/bloc/notifications_cubit.dart';
import '../presentation/bloc/unread_cubit.dart';

void registerNotifications(GetIt sl) {
  sl
    ..registerLazySingleton(() => NotificationsRemoteDataSource(sl()))
    ..registerLazySingleton(() => NotificationsRepository(sl()))
    // One for the whole app: the number on the bottom bar.
    ..registerLazySingleton(() => UnreadCubit(sl(), auth: sl.isRegistered<AuthBloc>() ? sl<AuthBloc>().stream : null))
    ..registerFactory(() => NotificationsCubit(sl(), sl()));
}
