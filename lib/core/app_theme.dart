import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static final ThemeData light = _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      surface: Colors.white, // cards
      onSurface: AppColors.textDark, // default text
      onSurfaceVariant: AppColors.textMuted,
      surfaceContainerHigh: const Color(0xFFDAEAF7), // search bar, dialogs
      outlineVariant: const Color(0xFFD6E2EA),
    ),
    background: AppColors.background,
  );

  static final ThemeData dark = _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF5CC8D2), // lighter teal: readable on dark
      onPrimary: const Color(0xFF00363B),
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      surface: AppColors.darkSurface, // cards
      onSurface: const Color(0xFFE4EDF1), // default text
      onSurfaceVariant: const Color(0xFFA9B8C0),
      surfaceContainerHigh: const Color(0xFF223540),
      outlineVariant: const Color(0xFF334651),
    ),
    background: AppColors.darkBackground,
  );

  static ThemeData _build(ColorScheme scheme, {required Color background}) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      // Bottom bar: teal pill behind the active icon, as in the Stitch design
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Colors.white
              : scheme.onSurfaceVariant,
        )),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
    );
  }
}