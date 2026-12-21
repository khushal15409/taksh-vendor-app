import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../bloc/registration_state.dart';

/// The "Verify" button and its result line, under the PAN and bank fields (the web form's "vfy" strip).
class VerifyStrip extends StatelessWidget {
  const VerifyStrip({super.key, required this.label, required this.ui, required this.onVerify});

  final String label;
  final VerifyUi ui;
  final VoidCallback? onVerify;

  @override
  Widget build(BuildContext context) {
    final busy = ui.status == VerifyStatus.busy;
    final done = ui.status == VerifyStatus.ok;
    final color = switch (ui.status) {
      VerifyStatus.ok => const Color(0xFF15803D),
      VerifyStatus.warn => const Color(0xFFB45309),
      VerifyStatus.bad => AppColors.danger,
      _ => AppColors.textMuted,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (done)
            const Icon(Icons.verified, color: Color(0xFF15803D), size: 22)
          else
            OutlinedButton(
              onPressed: busy ? null : onVerify,
              child: busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(label),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(ui.message, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          ),
        ],
      ),
    );
  }
}
