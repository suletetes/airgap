import 'package:flutter/material.dart';

/// Single source of truth for colour, type and spacing.
/// No widget may hard-code a colour value.
abstract final class AppTokens {
  static const background = Color(0xFF0B1220);
  static const surface = Color(0xFF121C2E);
  static const surfaceElevated = Color(0xFF1B2942);
  static const onDevice = Color(0xFF34D399);
  static const inCloud = Color(0xFF60A5FA);
  static const cached = Color(0xFFFBBF24);
  static const unavailable = Color(0xFF9FB0C9);
  static const blocked = Color(0xFFF87171);
  static const primaryText = Color(0xFFE6EDF3);
  static const secondaryText = Color(0xFF9FB0C9);
  // 36% white over #0B1220 ≈ 3.3:1 — meets WCAG 1.4.11 non-text contrast.
  static const hairline = Color(0x5CFFFFFF);

  static const space4 = 4.0;
  static const space8 = 8.0;
  static const space12 = 12.0;
  static const space16 = 16.0;
  static const space24 = 24.0;
  static const space32 = 32.0;

  static const radius = 14.0;
  static const touchTarget = 48.0;

  static ColorScheme get darkScheme => ColorScheme.fromSeed(
        seedColor: onDevice,
        brightness: Brightness.dark,
        surface: surface,
        onSurface: primaryText,
        error: blocked,
      );

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        scaffoldBackgroundColor: background,
        cardTheme: CardThemeData(
          color: surface,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: const BorderSide(color: hairline),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: const BorderSide(color: hairline),
          ),
        ),
        textTheme: const TextTheme(
          displayMedium: TextStyle(
            fontSize: 28,
            height: 34 / 28,
            fontWeight: FontWeight.w600,
            color: primaryText,
          ),
          titleLarge: TextStyle(
            fontSize: 22,
            height: 28 / 22,
            fontWeight: FontWeight.w600,
            color: primaryText,
          ),
          titleMedium: TextStyle(
            fontSize: 18,
            height: 24 / 18,
            fontWeight: FontWeight.w500,
            color: primaryText,
          ),
          bodyLarge: TextStyle(
            fontSize: 16,
            height: 24 / 16,
            color: primaryText,
          ),
          labelLarge: TextStyle(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: FontWeight.w600,
            color: primaryText,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            height: 16 / 12,
            color: secondaryText,
          ),
        ),
      );
}
