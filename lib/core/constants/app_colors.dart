import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Brand palette (sampled from the MediNotes logo)
  static const Color primary = Color(0xFF005CC4); // Logo blue
  static const Color primaryLight = Color(0xFF44A4FC); // Logo sky blue
  static const Color primaryContainer = Color(0xFFDCEBFF); // Blue tint
  static const Color onPrimary = Colors.white;

  // Secondary & Accents
  static const Color secondary = Color(0xFF0B8A3E); // Deep logo green (readable text)
  static const Color secondaryContainer = Color(0xFFDDF6E7); // Green tint
  static const Color brandGreen = Color(0xFF0CBC54); // Logo green (fills & highlights)
  static const Color accent = Color(0xFFF59E0B); // Amber 500

  // Background & Surfaces
  static const Color background = Color(0xFFF8FAFC); // Slate 50
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF1F5F9); // Slate 100

  // Text colors
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400

  // Functional / Status
  static const Color success = Color(0xFF16A34A);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorContainer = Color(0xFFFEE2E2);

  // Borders & Dividers
  static const Color border = Color(0xFFE2E8F0); // Slate 200
  static const Color divider = Color(0xFFCBD5E1); // Slate 300
}
