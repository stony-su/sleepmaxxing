import 'package:flutter/material.dart';

/// Midnight Pastel (spec §1/§5): deep indigo nights, soft lavender,
/// warm candle-gold, mint accents.
abstract final class Palette {
  static const night900 = Color(0xFF0F0C1A);
  static const night700 = Color(0xFF1B1530);
  static const night500 = Color(0xFF241B3E);
  static const night300 = Color(0xFF3A2D63);
  static const lavenderDim = Color(0xFF5A4A8F);
  static const lavender = Color(0xFFB39DF1);
  static const candleGold = Color(0xFFFFE9A8);
  static const mint = Color(0xFF9FEBD6);
  static const textPrimary = Color(0xFFEDE8FA);
  static const textSecondary = Color(0xFF8D80B8);
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: Palette.lavender,
    secondary: Palette.candleGold,
    tertiary: Palette.mint,
    surface: Palette.night700,
    onSurface: Palette.textPrimary,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.night900,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Palette.textPrimary,
      elevation: 0,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Palette.night300,
      contentTextStyle: TextStyle(color: Palette.textPrimary),
    ),
  );
}
