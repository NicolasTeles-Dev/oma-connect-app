import 'package:flutter/material.dart';

import 'screens/pairing_page.dart';
import 'theme/app_theme.dart';

class OmaConnectApp extends StatelessWidget {
  const OmaConnectApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Oma Connect',
    debugShowCheckedModeBanner: false,
    themeMode: ThemeMode.system,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    home: const PairingPage(),
  );
}
