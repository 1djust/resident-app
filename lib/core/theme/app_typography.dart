
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTypography {
  static TextStyle get _baseStyle => GoogleFonts.inter(
        color: AppColors.textPrimary,
      );

  // Display
  static TextStyle get displayLarge => _baseStyle.copyWith(
        fontSize: 57,
        height: 64 / 57,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.25,
      );
  static TextStyle get displayMedium => _baseStyle.copyWith(
        fontSize: 45,
        height: 52 / 45,
        fontWeight: FontWeight.bold,
        letterSpacing: 0,
      );
  static TextStyle get displaySmall => _baseStyle.copyWith(
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.bold,
        letterSpacing: 0,
      );

  // Headline
  static TextStyle get headlineLarge => _baseStyle.copyWith(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      );
  static TextStyle get headlineMedium => _baseStyle.copyWith(
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      );
  static TextStyle get headlineSmall => _baseStyle.copyWith(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      );

  // Title
  static TextStyle get titleLarge => _baseStyle.copyWith(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
      );
  static TextStyle get titleMedium => _baseStyle.copyWith(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
      );
  static TextStyle get titleSmall => _baseStyle.copyWith(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
      );

  // Body
  static TextStyle get bodyLarge => _baseStyle.copyWith(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.normal,
        letterSpacing: 0.5,
      );
  static TextStyle get bodyMedium => _baseStyle.copyWith(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.normal,
        letterSpacing: 0.25,
      );
  static TextStyle get bodySmall => _baseStyle.copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.normal,
        letterSpacing: 0.4,
      );

  // Label
  static TextStyle get labelLarge => _baseStyle.copyWith(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
      );
  static TextStyle get labelMedium => _baseStyle.copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
      );
  static TextStyle get labelSmall => _baseStyle.copyWith(
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
      );
}
