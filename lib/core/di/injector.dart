import 'package:get_it/get_it.dart';

/// Service locator. Same conventions as taksh_e_commerce:
/// - DataSources, Repositories, UseCases -> registerLazySingleton
/// - BLoCs / Cubits -> registerFactory
/// Phase 1 (UI only) registers nothing yet; features add their own
/// `di/<feature>_di.dart` when the backend is wired.
final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  // intentionally empty in the UI-only phase
}
