import 'package:flutter/material.dart';

import 'screens/pairing_page.dart';
import 'theme/app_theme.dart';

class OmaConnectApp extends StatefulWidget {
  const OmaConnectApp({super.key});

  @override
  State<OmaConnectApp> createState() => _OmaConnectAppState();
}

class _OmaConnectAppState extends State<OmaConnectApp> {
  final _themeController = AppThemeController.instance;

  @override
  void initState() {
    super.initState();
    _themeController.addListener(_onThemeChanged);
    _themeController.load();
  }

  void _onThemeChanged() => setState(() {});

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Oma Connect',
    debugShowCheckedModeBanner: false,
    themeMode: ThemeMode.light,
    theme: AppTheme.from(_themeController.selected),
    darkTheme: AppTheme.from(_themeController.selected),
    home: const PairingPage(),
  );
}
