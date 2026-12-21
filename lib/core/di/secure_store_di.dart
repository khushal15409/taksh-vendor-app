import 'package:get_it/get_it.dart';

import '../utils/secure_store.dart';

void registerSecureStore(GetIt getIt) {
  getIt.registerLazySingleton<SecureStore>(() => SecureStoreImpl());
}
