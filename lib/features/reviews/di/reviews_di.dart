import 'package:get_it/get_it.dart';

import '../data/datasources/reviews_remote_datasource.dart';
import '../data/repositories/reviews_repository.dart';
import '../presentation/bloc/reviews_cubit.dart';

void registerReviews(GetIt sl) {
  sl
    ..registerLazySingleton(() => ReviewsRemoteDataSource(sl()))
    ..registerLazySingleton(() => ReviewsRepository(sl()))
    ..registerFactory(() => ReviewsCubit(sl()));
}
