import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Shown while the saved login is being checked; the router then moves on by itself
/// (dashboard if signed in, login if not).
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', width: 180),
            const SizedBox(height: 12),
            const Text(
              'Vendor Panel',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.slate500),
            ),
            const SizedBox(height: 32),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
