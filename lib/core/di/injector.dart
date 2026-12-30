import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/attributes/di/attributes_di.dart';
import '../../features/auth/di/auth_di.dart';
import '../../features/auth/di/registration_di.dart';
import '../../features/dashboard/di/dashboard_di.dart';
import '../../features/documentation/di/documentation_di.dart';
import '../../features/inventory/di/inventory_di.dart';
import '../../features/products/data/datasources/product_remote_data_source.dart';
import '../../features/products/data/repositories/product_repository.dart';
import '../../features/intro/data/intro_store.dart';
import '../../features/notifications/di/notifications_di.dart';
import '../../features/returns/di/returns_di.dart';
import '../../features/reviews/di/reviews_di.dart';
import '../../features/salesman/di/salesman_di.dart';
import '../../features/settings/di/bank_di.dart';
import '../../features/settings/di/settings_di.dart';
import '../../features/sub_users/di/sub_users_di.dart';
import '../../features/support/di/support_di.dart';
import '../../features/wallet/di/wallet_di.dart';
import '../network/api_client.dart';
import '../network/session_events.dart';
import '../utils/first_launch.dart';
import 'secure_store_di.dart';

/// Service locator. Same conventions as taksh_e_commerce:
/// - DataSources, Repositories, UseCases -> registerLazySingleton
/// - BLoCs / Cubits -> registerFactory (AuthBloc is the one app-wide exception, see auth_di.dart)
final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  registerSecureStore(sl);
  // Read once at start so the router can tell, without waiting, whether the intro was already seen.
  final prefs = await SharedPreferences.getInstance();
  await forgetSignInOfRemovedApp(prefs, sl());
  sl.registerSingleton<IntroStore>(IntroStore(prefs));
  sl.registerLazySingleton(() => SessionEvents());
  sl.registerLazySingleton(
    () => ApiClient(secureStore: sl(), sessionEvents: sl()),
  );

  registerAuth(sl);
  registerRegistration(sl);
  registerDashboard(sl);
  registerAttributes(sl);
  registerInventory(sl);
  registerReturns(sl);
  registerReviews(sl);
  registerWallet(sl);
  registerBank(sl);
  registerSettings(sl);
  registerSupport(sl);
  registerSubUsers(sl);
  registerNotifications(sl);
  registerSalesman(sl);
  registerDocumentation(sl);
  sl
    ..registerLazySingleton(() => ProductRemoteDataSource(sl()))
    ..registerLazySingleton(() => ProductRepository(sl()));
}
