import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const sky = Color(0xFFD3EAF7);
  static const blue = Color(0xFFAED9F1);
  static const cyan = Color(0xFF8BC9EB);
  static const slate = Color(0xFF5A839A);
  static const ink = Color(0xFF314956);
  static const black = Color(0xFF080B10);
  static const nightSurface = Color(0xFF101720);
  static const line = Color(0xFF263442);
}

abstract final class AppTheme {
  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppPalette.slate,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppPalette.slate,
          onPrimary: Colors.white,
          secondary: AppPalette.cyan,
          surface: AppPalette.sky,
          onSurface: AppPalette.ink,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.black,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.black,
        foregroundColor: AppPalette.sky,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.nightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
          side: const BorderSide(color: AppPalette.line),
        ),
      ),
      useMaterial3: true,
    );
  }

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppPalette.cyan,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppPalette.cyan,
          onPrimary: AppPalette.ink,
          secondary: AppPalette.blue,
          surface: AppPalette.black,
          onSurface: AppPalette.sky,
          surfaceContainer: AppPalette.nightSurface,
        );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: AppPalette.black,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppPalette.black,
        foregroundColor: AppPalette.sky,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.nightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
          side: const BorderSide(color: AppPalette.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          side: const BorderSide(color: AppPalette.line),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.nightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: AppPalette.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: AppPalette.line),
        ),
      ),
      useMaterial3: true,
    );
  }
}
