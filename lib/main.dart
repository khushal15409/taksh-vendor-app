import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/injector.dart';

/// Production entry point.
/// Phase 1 is UI only: every screen reads mock data, nothing calls the backend.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const TakshVendorApp());
}
