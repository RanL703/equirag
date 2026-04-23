import 'package:flutter/material.dart';

class AppTheme {
  static const Color ink = Color(0xFF121621);
  static const Color parchment = Color(0xFFF4EFE6);
  static const Color sun = Color(0xFFE0A33A);
  static const Color rust = Color(0xFF9F3B2E);
  static const Color moss = Color(0xFF305A4D);
  static const Color sky = Color(0xFF84A7C1);
  static const Color slate = Color(0xFF53606E);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: sun,
      brightness: Brightness.light,
      primary: ink,
      secondary: sun,
      tertiary: sky,
      surface: parchment,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: parchment,
      appBarTheme: const AppBarTheme(
        backgroundColor: parchment,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 56,
          height: 0.94,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.8,
          color: ink,
        ),
        displayMedium: TextStyle(
          fontSize: 40,
          height: 1,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          color: ink,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.55,
          color: ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.45,
          color: slate,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.84),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: const BorderSide(color: Color(0xFFDDD1BF)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.86),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFCFBFAC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFCFBFAC)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: sun, width: 1.6),
        ),
      ),
    );
  }
}
