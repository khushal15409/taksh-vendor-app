import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Loading, or why it failed with a retry.
class TkLoadOrRetry extends StatelessWidget {
  const TkLoadOrRetry({super.key, required this.error, required this.onRetry});
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: error == null
            ? const CircularProgressIndicator(color: AppColors.primary)
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF64748B))),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
                  ],
                ),
              ),
      );
}
