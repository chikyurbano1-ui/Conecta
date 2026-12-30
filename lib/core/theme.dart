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
  cardTheme: const CardThemeData(
    color: ConectaColors.surface,
    elevation: 0,
    margin: EdgeInsets.zero,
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
