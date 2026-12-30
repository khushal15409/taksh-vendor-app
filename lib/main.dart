import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injector.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';

/// Production entry point.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  // Restore the saved login; the router shows the splash until this finishes.
  sl<AuthBloc>().add(const AuthCheckRequested());
  runApp(const TakshVendorApp());
}
