import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // This loads the saved theme (light/dark) from shared preferences.
  await ThemeController.instance.load();

  // This launches the root Flutter app widget.
  runApp(const CentsAndSensibilityApp());
}

// This widget sets up the MaterialApp with light/dark themes
// and starts the app at AuthGate instead of directly at MainPage.
class CentsAndSensibilityApp extends StatelessWidget {
  const CentsAndSensibilityApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeCtrl = ThemeController.instance;

    return AnimatedBuilder(
      animation: themeCtrl,
      builder: (context, _) {
        return MaterialApp(
          title: 'Cents & Sensibility',
          debugShowCheckedModeBanner: false,
          themeMode: themeCtrl.themeMode,
          theme: themeCtrl.lightTheme,
          darkTheme: themeCtrl.darkTheme,
          // AuthGate controls PIN + biometric MFA, then shows MainPage.
          home: const AuthGate(),
        );
      },
    );
  }
}
