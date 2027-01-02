import 'package:flutter/material.dart';

abstract final class ConectaColors {
  static const purple = Color(0xFF7C3AED);
  static const lilac = Color(0xFFA78BFA);
  static const black = Color(0xFF0D0A12);
  static const surface = Color(0xFF1A1424);
  static const white = Color(0xFFFFFFFF);
}

final ThemeData conectaTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: ConectaColors.purple,
    brightness: Brightness.dark,
  ).copyWith(
    primary: ConectaColors.purple,
    onPrimary: ConectaColors.white,
    surface: ConectaColors.black,
    onSurface: ConectaColors.white,
  ),
  scaffoldBackgroundColor: ConectaColors.black,
  cardTheme: CardThemeData(
    color: ConectaColors.surface,
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0x33A78BFA)),
    ),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: ConectaColors.black,
    surfaceTintColor: Colors.transparent,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
  ),
  // Transición suave entre pantallas en todos los equipos.
  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      for (final platform in TargetPlatform.values)
        platform: const FadeForwardsPageTransitionsBuilder(),
    },
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: ConectaColors.surface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
  ),
);
