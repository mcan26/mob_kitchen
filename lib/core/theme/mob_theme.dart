import 'package:flutter/material.dart';

import 'mob_colors.dart';

/// Cached, zero-jank editorial dark theme (avoids runtime GoogleFonts HTTP stalls).
abstract final class MobTheme {
  static final ThemeData darkTheme = _buildDarkTheme();

  static ThemeData _buildDarkTheme() {
    const baseTextStyle = TextStyle(color: MobColors.textPrimary);

    const textTheme = TextTheme(
      displayLarge: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        color: MobColors.textPrimary,
        letterSpacing: -0.8,
        height: 1.15,
      ),
      displayMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: MobColors.textPrimary,
        letterSpacing: -0.6,
        height: 1.2,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: MobColors.textPrimary,
        letterSpacing: -0.4,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: MobColors.textPrimary,
        letterSpacing: -0.2,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: MobColors.textPrimary,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: MobColors.textSecondary,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: MobColors.textPrimary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: MobColors.background,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme.dark(
        primary: MobColors.primary,
        onPrimary: Colors.white,
        secondary: MobColors.gold,
        onSecondary: Colors.black,
        surface: MobColors.surface,
        onSurface: MobColors.textPrimary,
        error: MobColors.red,
      ),
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: MobColors.background,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: MobColors.textPrimary,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(color: MobColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: MobColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MobColors.border, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: MobColors.surface,
        selectedColor: MobColors.primary,
        side: const BorderSide(color: MobColors.border),
        labelStyle: baseTextStyle.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MobColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MobColors.textPrimary,
          side: const BorderSide(color: MobColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MobColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MobColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MobColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: MobColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(
          fontSize: 14,
          color: MobColors.textMuted,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MobColors.border,
        thickness: 1,
      ),
    );
  }
}
