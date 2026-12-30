import 'package:get_it/get_it.dart';

import '../../salesman/presentation/bloc/load_cubit.dart';
import '../data/documentation_repository.dart';

void registerDocumentation(GetIt sl) {
  sl
    ..registerLazySingleton(() => DocumentationRepository(sl()))
    ..registerFactoryParam<LoadCubit<Documentation>, bool, void>(
      (salesman, _) => LoadCubit(() => sl<DocumentationRepository>().page(salesman: salesman)),
    );
}
