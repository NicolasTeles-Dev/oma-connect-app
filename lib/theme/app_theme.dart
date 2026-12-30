import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OmaThemeOption {
  const OmaThemeOption({
    required this.name,
    required this.background,
    required this.surface,
    required this.foreground,
    required this.accent,
  });

  final String name;
  final Color background;
  final Color surface;
  final Color foreground;
  final Color accent;

  static const all = <OmaThemeOption>[
    OmaThemeOption(
      name: 'Tokyo Night',
      background: Color(0xFF1A1B26),
      surface: Color(0xFF24283B),
      foreground: Color(0xFFC0CAF5),
      accent: Color(0xFF7AA2F7),
    ),
    OmaThemeOption(
      name: 'Catppuccin',
      background: Color(0xFF1E1E2E),
      surface: Color(0xFF313244),
      foreground: Color(0xFFCDD6F4),
      accent: Color(0xFFCBA6F7),
    ),
    OmaThemeOption(
      name: 'Everforest',
      background: Color(0xFF2D353B),
      surface: Color(0xFF343F44),
      foreground: Color(0xFFD3C6AA),
      accent: Color(0xFFA7C080),
    ),
    OmaThemeOption(
      name: 'Gruvbox',
      background: Color(0xFF282828),
      surface: Color(0xFF3C3836),
      foreground: Color(0xFFEBDBB2),
      accent: Color(0xFFFABD2F),
    ),
    OmaThemeOption(
      name: 'Nord',
      background: Color(0xFF2E3440),
      surface: Color(0xFF3B4252),
      foreground: Color(0xFFE5E9F0),
      accent: Color(0xFF88C0D0),
    ),
    OmaThemeOption(
      name: 'Osaka Jade',
      background: Color(0xFF111C18),
      surface: Color(0xFF1A2A23),
      foreground: Color(0xFFD5E8D4),
      accent: Color(0xFF7BC8A4),
    ),
    OmaThemeOption(
      name: 'Latte',
      background: Color(0xFFEFF1F5),
      surface: Color(0xFFE6E9EF),
      foreground: Color(0xFF4C4F69),
      accent: Color(0xFF8839EF),
    ),
  ];
}

class AppThemeController extends ChangeNotifier {
  AppThemeController._();
  static final instance = AppThemeController._();
  static const _preferenceKey = 'selected_app_theme';
  String _selectedName = OmaThemeOption.all.first.name;

  OmaThemeOption get selected => OmaThemeOption.all.firstWhere(
    (theme) => theme.name == _selectedName,
    orElse: () => OmaThemeOption.all.first,
  );

  Future<void> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedName = preferences.getString(_preferenceKey);
      if (savedName != null &&
          OmaThemeOption.all.any((theme) => theme.name == savedName)) {
        _selectedName = savedName;
        notifyListeners();
      }
    } on Object {
      // Theme selection remains usable when local preferences are unavailable.
    }
  }

  Future<void> select(OmaThemeOption theme) async {
    if (_selectedName == theme.name) return;
    _selectedName = theme.name;
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_preferenceKey, theme.name);
    } on Object {
      // Keep the in-memory selection active for this app session.
    }
  }
}

abstract final class AppTheme {
  static ThemeData from(OmaThemeOption palette) {
    final isLight =
        ThemeData.estimateBrightnessForColor(palette.background) ==
        Brightness.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.accent,
          brightness: isLight ? Brightness.light : Brightness.dark,
        ).copyWith(
          primary: palette.accent,
          onPrimary: isLight ? Colors.white : palette.background,
          secondary: palette.foreground,
          surface: palette.background,
          onSurface: palette.foreground,
          surfaceContainer: palette.surface,
        );
    final border = palette.foreground.withValues(alpha: 0.15);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.foreground,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5),
          side: BorderSide(color: border),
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
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: BorderSide(color: border),
        ),
      ),
      useMaterial3: true,
    );
  }
}
