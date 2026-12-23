import 'package:flutter/material.dart';

/// Colours taken from the Taksh vendor web panel (taksh-vendor Tailwind classes).
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFFF49A00);
  static const Color primaryDark = Color(0xFFDD8B00);
  static const Color primarySoft = Color(0xFFFFF4E6);

  // Text
  static const Color text = Color(0xFF232323);
  static const Color textBody = Color(0xFF4F4F4F);
  static const Color textMuted = Color(0xFF6D6D6D);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate500 = Color(0xFF64748B);

  // Surfaces and borders
  static const Color background = Colors.white; // page background

  /// The one shadow every card uses, so cards stand out on the white page.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x1F0F172A), blurRadius: 16, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 3),
  ];
  static const Color slateBg = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFD1D1D1);
  static const Color borderSoft = Color(0xFFDBE5EE);
  static const Color borderHeader = Color(0xFFE8EDF2);

  static const Color successDeep = Color(0xFF16A34A);

  // Header / pill borders on the web panel
  static const Color line = Color(0xFFDBE5EE);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF2563EB);

  // Sidebar item accents (menu icons on the web panel)
  static const Color kpi = Color(0xFF0D9488);
  static const Color products = Color(0xFF2563EB);
  static const Color attributes = Color(0xFF7C3AED);
  static const Color inventory = Color(0xFF16A34A);
  static const Color orders = Color(0xFF9333EA);
  static const Color returns = Color(0xFFE11D48);
  static const Color reviews = Color(0xFFDB2777);
  static const Color support = Color(0xFF0EA5E9);
  static const Color subUsers = Color(0xFF0891B2);
}
