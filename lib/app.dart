import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injector.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/tap_to_close_keyboard.dart';

class TakshVendorApp extends StatelessWidget {
  const TakshVendorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: sl<AuthBloc>(),
      child: MaterialApp.router(
        title: 'Taksh Vendor',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: AppRouter.router,
        builder: (_, child) => TapToCloseKeyboard(child: child!),
      ),
    );
  }
}
