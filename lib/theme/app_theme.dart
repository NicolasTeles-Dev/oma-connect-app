import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const sky = Color(0xFFD3EAF7);
  static const blue = Color(0xFFAED9F1);
  static const cyan = Color(0xFF8BC9EB);
  static const slate = Color(0xFF5A839A);
  static const ink = Color(0xFF314956);
  static const black = Color(0xFF000000);
  static const nightSurface = Color(0xFF111111);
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
        color: Colors.white.withValues(alpha: 0.68),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      useMaterial3: true,
    );
  }
}
