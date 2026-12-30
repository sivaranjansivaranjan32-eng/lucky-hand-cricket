import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary Stadium Emerald Palette
  static const Color pitchGreen = Color(0xFF0D6B44);
  static const Color stadiumEmerald = Color(0xFF138A57);
  static const Color brightTurf = Color(0xFF22B573);
  static const Color deepNight = Color(0xFF0A1F18);
  static const Color darkSurface = Color(0xFF112A21);
  static const Color cardSurface = Color(0xFF16382B);

  // Accent Trophy Gold & Broadcast Highlights
  static const Color trophyGold = Color(0xFFF5B727);
  static const Color warmAmber = Color(0xFFFF9800);
  static const Color boundaryBlue = Color(0xFF2196F3);
  static const Color wicketRed = Color(0xFFE53935);
  static const Color softCream = Color(0xFFF7FBF8);
  static const Color lightBorder = Color(0xFFCDE2D6);

  // High Contrast (Visually Impaired Mode)
  static const Color hcBackground = Color(0xFF000000);
  static const Color hcSurface = Color(0xFF121212);
  static const Color hcPrimary = Color(0xFFFFD600);
  static const Color hcAccent = Color(0xFF00E5FF);
  static const Color hcText = Color(0xFFFFFFFF);
}

class AppTheme {
  AppTheme._();

  static ThemeData buildTheme({bool highContrast = false}) {
    if (highContrast) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.hcBackground,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.hcPrimary,
          onPrimary: Colors.black,
          secondary: AppColors.hcAccent,
          onSecondary: Colors.black,
          surface: AppColors.hcSurface,
          onSurface: AppColors.hcText,
          error: Color(0xFFFF5252),
          onError: Colors.black,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.hcBackground,
          foregroundColor: AppColors.hcPrimary,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.hcPrimary,
          ),
        ),
        cardTheme: CardThemeData(
          color: AppColors.hcSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.hcPrimary, width: 2),
          ),
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.hcPrimary,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 58),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.hcPrimary,
            side: const BorderSide(color: AppColors.hcPrimary, width: 2),
            minimumSize: const Size(double.infinity, 56),
            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.hcSurface,
          labelStyle: const TextStyle(color: AppColors.hcText, fontSize: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.hcPrimary, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.hcText, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.hcPrimary, width: 2.5),
          ),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: AppColors.hcText),
          headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.hcText),
          titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.hcText),
          titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.hcText),
          bodyLarge: TextStyle(fontSize: 17, color: AppColors.hcText),
          bodyMedium: TextStyle(fontSize: 15, color: AppColors.hcText),
        ),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.deepNight,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.trophyGold,
        onPrimary: Color(0xFF1A1400),
        secondary: AppColors.brightTurf,
        onSecondary: Colors.black,
        surface: AppColors.darkSurface,
        onSurface: Colors.white,
        error: AppColors.wicketRed,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.deepNight,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.brightTurf.withValues(alpha: 0.2)),
        ),
        elevation: 2,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.trophyGold,
          foregroundColor: const Color(0xFF1A1400),
          minimumSize: const Size(double.infinity, 54),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: AppColors.brightTurf.withValues(alpha: 0.65), width: 1.5),
          minimumSize: const Size(double.infinity, 52),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.45)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.brightTurf.withValues(alpha: 0.35)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.brightTurf.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.trophyGold, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.stadiumEmerald,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.trophyGold,
        unselectedItemColor: Colors.white60,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerColor: Colors.white12,
    );
  }
}
