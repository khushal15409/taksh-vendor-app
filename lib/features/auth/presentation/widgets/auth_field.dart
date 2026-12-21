import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';

/// Labelled text field with validation, used by the login and registration forms.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.required = false,
    this.keyboardType,
    this.maxLength,
    this.digitsOnly = false,
    this.uppercase = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.helper,
    this.prefixText,
    this.validator,
    this.textAlign = TextAlign.start,
    this.onChanged,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final bool required;
  final TextInputType? keyboardType;
  final int? maxLength;
  final bool digitsOnly;
  final bool uppercase;
  final bool readOnly;
  final int maxLines;
  final String? helper;
  final String? prefixText;
  final String? Function(String?)? validator;
  final TextAlign textAlign;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700),
              children: [
                if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.danger)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            readOnly: readOnly,
            maxLines: maxLines,
            maxLength: maxLength,
            textAlign: textAlign,
            keyboardType: keyboardType,
            textCapitalization: uppercase ? TextCapitalization.characters : TextCapitalization.none,
            onChanged: onChanged,
            inputFormatters: [
              if (digitsOnly) FilteringTextInputFormatter.digitsOnly,
              if (uppercase) UpperCaseTextFormatter(),
            ],
            validator: validator ??
                (required
                    ? (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null
                    : null),
            decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              prefixText: prefixText,
              filled: readOnly,
              fillColor: readOnly ? AppColors.slateBg : null,
            ),
          ),
          if (helper != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(helper!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ),
        ],
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
