import 'package:flutter/material.dart';

class AppColors {
  // Primary Palette (Indigo)
  static const Color primary50 = Color(0xFFEEF2FF);
  static const Color primary100 = Color(0xFFE0E7FF);
  static const Color primary200 = Color(0xFFC7D2FE);
  static const Color primary300 = Color(0xFFA5B4FC);
  static const Color primary400 = Color(0xFF818CF8);
  static const Color primary500 = Color(0xFF6366F1); // Main
  static const Color primary600 = Color(0xFF4F46E5);
  static const Color primary700 = Color(0xFF4338CA);
  static const Color primary800 = Color(0xFF3730A3);
  static const Color primary900 = Color(0xFF312E81);

  // Secondary Palette (Teal)
  static const Color secondary50 = Color(0xFFF0FDFA);
  static const Color secondary100 = Color(0xFFCCFBF1);
  static const Color secondary200 = Color(0xFF99F6E4);
  static const Color secondary300 = Color(0xFF5EEAD4);
  static const Color secondary400 = Color(0xFF2DD4BF);
  static const Color secondary500 = Color(0xFF14B8A6); // Main
  static const Color secondary600 = Color(0xFF0D9488);
  static const Color secondary700 = Color(0xFF0F766E);
  static const Color secondary800 = Color(0xFF115E59);
  static const Color secondary900 = Color(0xFF134E4A);

  // Semantic Colors
  static const Color success = Color(0xFF10B981); // Emerald
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error = Color(0xFFF43F5E); // Rose
  static const Color info = Color(0xFF3B82F6); // Blue

  // Neutral Colors
  static const Color background = Color(0xFFF8FAFC); // Slate 50
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9); // Slate 100
  static const Color outline = Color(0xFFCBD5E1); // Slate 300
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textTertiary = Color(0xFF94A3B8); // Slate 400

  // Role Colors
  static const Color roleResident = primary600; // Indigo
  static const Color roleSecurity = secondary500; // Teal
  static const Color roleManagement = warning; // Amber

  // Admin Dashboard Colors (from design system)
  static const Color adminPrimary = Color(0xFF3B82F6); // Blue
  static const Color adminSecondary = Color(0xFF60A5FA); // Light Blue
  static const Color adminCTA = Color(0xFFF97316); // Orange
  static const Color adminBackground = Color(0xFFF8FAFC); // Slate 50

  // Status Colors for Admin
  static const Color statusPaid = Color(0xFF10B981); // Green
  static const Color statusPending = Color(0xFFF59E0B); // Yellow
  static const Color statusOverdue = Color(0xFFEF4444); // Red
  static const Color statusCritical = Color(0xFFDC2626); // Dark Red
  static const Color statusHigh = Color(0xFFF97316); // Orange
  static const Color statusMedium = Color(0xFF3B82F6); // Blue
  static const Color statusLow = Color(0xFF10B981); // Green
}
