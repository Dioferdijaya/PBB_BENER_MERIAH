import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pbb_mobile/theme/admin_design_system.dart';

class AppTheme {
  AppTheme._();

  // ── Colors (60-30-10 Enterprise Slate & Crimson Tokens) ──
  static const Color redPrimary = AdminTokens.primary;       // #DC2626 (10% Accent)
  static const Color redDark = AdminTokens.primaryHover;     // #B91C1C
  static const Color redLight = Color(0xFFEF4444);           // Red 500
  static const Color red50 = AdminTokens.primarySurface;     // #FEF2F2
  static const Color red100 = AdminTokens.primaryBorder;     // #FECACA

  static const Color white = AdminTokens.surfaceWhite;       // #FFFFFF
  static const Color background = AdminTokens.slate50;       // #F8FAFC (60% Neutral)
  static const Color cardBg = AdminTokens.surfaceWhite;      // #FFFFFF
  static const Color textPrimary = AdminTokens.slate900;     // #0F172A
  static const Color textSecondary = AdminTokens.slate600;   // #475569
  static const Color textMuted = AdminTokens.slate400;       // #94A3B8
  static const Color border = AdminTokens.slate200;          // #E2E8F0 (30% Secondary Border)
  static const Color success = AdminTokens.success;          // #16A34A
  static const Color successBg = AdminTokens.successSurface; // #F0FDF4
  static const Color error = AdminTokens.danger;             // #DC2626

  // ── Solid Accent (No glossy gradients) ──
  static const LinearGradient redGradient = LinearGradient(
    colors: [AdminTokens.primary, AdminTokens.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Strict Radius Tokens ──
  static const double radiusSm = 6.0;    // Badge / Tag
  static const double radiusMd = 8.0;    // Button / Input / Select
  static const double radiusLg = 12.0;   // Card / Modal / Container
  static const double radiusFull = 9999.0; // Pill Counter

  // ── Theme Data ──
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: redPrimary,
        primary: redPrimary,
        onPrimary: white,
        surface: white,
        error: error,
      ),
      textTheme: GoogleFonts.interTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        shape: const Border(
          bottom: BorderSide(color: border, width: 1.0),
        ),
        iconTheme: const IconThemeData(color: textPrimary, size: 20),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
          letterSpacing: -0.2,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AdminTokens.space12,
          vertical: AdminTokens.space12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: border, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: border, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: redPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: error, width: 1.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        hintStyle: GoogleFonts.inter(
          color: textMuted,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        errorStyle: GoogleFonts.inter(
          color: error,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        prefixIconColor: AdminTokens.slate500,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: redPrimary,
          foregroundColor: white,
          padding: const EdgeInsets.symmetric(
            horizontal: AdminTokens.space16,
            vertical: AdminTokens.space12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: border, width: 1.0),
        ),
      ),
    );
  }
}
