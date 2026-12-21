import 'package:flutter/material.dart';
import 'lg_tokens.dart';

/// Convenience aliases mapped to the `LaboratoryManagement/Frontend` token palette.
class AppColors {
  AppColors._();

  // Brand Accent: scientific cobalt blue (replaces legacy teal)
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color secondary = Color(0xFF0D9488);
  static const Color secondaryLight = Color(0xFF2DD4BF);

  // Semantic Status Colors
  static const Color success = Color(0xFF16A34A);
  static const Color successText = Color(0xFF15803D);
  static const Color successBgLight = Color(0x1F16A34A);
  static const Color successBgDark = Color(0x264ADE80);

  static const Color warning = Color(0xFFD97706);
  static const Color warningText = Color(0xFFB45309);
  static const Color warningBgLight = Color(0x24D97706);
  static const Color warningBgDark = Color(0x26FBBF24);

  static const Color error = Color(0xFFDC2626);
  static const Color errorText = Color(0xFFB91C1C);
  static const Color errorBgLight = Color(0x1FDC2626);
  static const Color errorBgDark = Color(0x26F87171);

  static const Color info = Color(0xFF2563EB);
  static const Color infoText = Color(0xFF1D4ED8);
  static const Color infoBgLight = Color(0x1F2563EB);
  static const Color infoBgDark = Color(0x2660A5FA);

  // Light Surfaces (from LgColors.light)
  static const Color lightBackground = Color(0xFFF4F4F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF8F8FA);
  static const Color lightBorder = Color(0x1418181B);
  static const Color lightBorderStrong = Color(0x2618181B);
  static const Color lightTextPrimary = Color(0xFF18181B);
  static const Color lightTextSecondary = Color(0xFF52525B);
  static const Color lightTextMuted = Color(0xFF71717A);

  // Dark Surfaces (from LgColors.dark)
  static const Color darkBackground = Color(0xFF09090B);
  static const Color darkSurface = Color(0xFF111113);
  static const Color darkSurfaceVariant = Color(0xFF18181B);
  static const Color darkBorder = Color(0x17FFFFFF);
  static const Color darkBorderStrong = Color(0x29FFFFFF);
  static const Color darkTextPrimary = Color(0xFFF4F4F5);
  static const Color darkTextSecondary = Color(0xFFA1A1AA);
  static const Color darkTextMuted = Color(0xFF71717A);

  static LgColors of(BuildContext context) => LgColors.of(context);
}
