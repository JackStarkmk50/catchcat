import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.scanner,
        surface: AppColors.surface,
        background: AppColors.background,
        error: AppColors.error,
        onPrimary: AppColors.textPrimary,
        onSecondary: AppColors.background,
        onSurface: AppColors.textPrimary,
        onBackground: AppColors.textPrimary,
      ),
      textTheme: _textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.textPrimary,
      ),
    );
  }

  static TextTheme get _textTheme {
    return TextTheme(
      // Bebas Neue for display/headers
      displayLarge: GoogleFonts.bebasNeue(
        fontSize: 72,
        color: AppColors.textPrimary,
        letterSpacing: 2,
      ),
      displayMedium: GoogleFonts.bebasNeue(
        fontSize: 56,
        color: AppColors.textPrimary,
        letterSpacing: 2,
      ),
      displaySmall: GoogleFonts.bebasNeue(
        fontSize: 40,
        color: AppColors.textPrimary,
        letterSpacing: 1.5,
      ),
      headlineLarge: GoogleFonts.bebasNeue(
        fontSize: 32,
        color: AppColors.textPrimary,
        letterSpacing: 1,
      ),
      headlineMedium: GoogleFonts.bebasNeue(
        fontSize: 24,
        color: AppColors.textPrimary,
        letterSpacing: 1,
      ),
      headlineSmall: GoogleFonts.bebasNeue(
        fontSize: 20,
        color: AppColors.textPrimary,
        letterSpacing: 0.5,
      ),
      // Nunito for body
      bodyLarge: GoogleFonts.nunito(
        fontSize: 16,
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w400,
      ),
      bodyMedium: GoogleFonts.nunito(
        fontSize: 14,
        color: AppColors.textPrimary,
      ),
      bodySmall: GoogleFonts.nunito(
        fontSize: 12,
        color: AppColors.textSecondary,
      ),
      // Share Tech Mono for stats/HUD
      labelLarge: GoogleFonts.shareTechMono(
        fontSize: 14,
        color: AppColors.textPrimary,
        letterSpacing: 0.5,
      ),
      labelMedium: GoogleFonts.shareTechMono(
        fontSize: 12,
        color: AppColors.textMuted,
        letterSpacing: 0.5,
      ),
      labelSmall: GoogleFonts.shareTechMono(
        fontSize: 10,
        color: AppColors.textMuted,
        letterSpacing: 1,
      ),
    );
  }
}
