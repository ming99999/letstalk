import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primary = Color(0xFFEBB447);
  static const Color backgroundLight = Color(0xFFF8F7F6);
  static const Color backgroundDark = Color(0xFF181511);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF2D281E);
  static const Color textPrimaryLight = Color(0xFF181511);
  static const Color textSecondaryLight = Color(0xFF6B7280);
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);
  static const Color danger = Color(0xFFEF4444);

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        surface: backgroundLight,
        error: danger,
      ),
      scaffoldBackgroundColor: backgroundLight,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).copyWith(
        titleLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: textPrimaryLight),
        titleMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: textPrimaryLight),
        bodyLarge: GoogleFonts.plusJakartaSans(color: textPrimaryLight),
        bodyMedium: GoogleFonts.plusJakartaSans(color: textPrimaryLight),
        bodySmall: GoogleFonts.plusJakartaSans(color: textSecondaryLight),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundLight,
        foregroundColor: textPrimaryLight,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        surface: backgroundDark,
        error: danger,
      ),
      scaffoldBackgroundColor: backgroundDark,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).copyWith(
        titleLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: textPrimaryDark),
        titleMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: textPrimaryDark),
        bodyLarge: GoogleFonts.plusJakartaSans(color: textPrimaryDark),
        bodyMedium: GoogleFonts.plusJakartaSans(color: textPrimaryDark),
        bodySmall: GoogleFonts.plusJakartaSans(color: textSecondaryDark),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundDark,
        foregroundColor: textPrimaryDark,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
