import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

//
// ─────────────────────────────────────────────────────────────
//  ENUM: AppThemeMode
//  This defines the three possible theme choices a user can select.
//  Using an enum ensures the value is always valid (system, light, dark).
// ─────────────────────────────────────────────────────────────
//
enum AppThemeMode { system, light, dark }

//
// ─────────────────────────────────────────────────────────────
//  EXTENSION: AppThemeModeKey
//  Adds helper methods to AppThemeMode to convert enum values to/from strings.
//  This is needed because SharedPreferences only stores strings.
// ─────────────────────────────────────────────────────────────
//
extension AppThemeModeKey on AppThemeMode {
  // Converts an enum to its string key for storage
  String get key => switch (this) {
        AppThemeMode.system => 'system',
        AppThemeMode.light  => 'light',
        AppThemeMode.dark   => 'dark',
      };

  // Converts a stored string key back into an enum value
  static AppThemeMode fromKey(String? key) {
    return switch (key) {
      'light' => AppThemeMode.light,
      'dark'  => AppThemeMode.dark,
      // Default to system if the value is missing or unknown
      _       => AppThemeMode.system,
    };
  }
}

//
// ─────────────────────────────────────────────────────────────
//  CLASS: ThemeController (Singleton)
//
//  This class manages the current theme setting for the app.
//  It acts as a central controller for:
//
//    • Reading the saved theme from SharedPreferences
//    • Updating the current theme
//    • Notifying all listening widgets when the theme changes
//
//  The controller is a singleton so the app has only ONE theme manager.
// ─────────────────────────────────────────────────────────────
//
class ThemeController extends ChangeNotifier {
  // Static instance so anything can access the controller as:
  //   ThemeController.instance
  static final ThemeController instance = ThemeController._();

  // Private constructor (enforces singleton pattern)
  ThemeController._();

  // Storage key for SharedPreferences
  static const _prefsKey = 'app_theme_mode';

  // Internal field storing the selected theme mode
  AppThemeMode _mode = AppThemeMode.system;

  // Public getter for UI access
  AppThemeMode get mode => _mode;

  // Maps the enum to Flutter's built-in ThemeMode values
  ThemeMode get themeMode => switch (_mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light  => ThemeMode.light,
        AppThemeMode.dark   => ThemeMode.dark,
      };

  //
  // ─────────────────────────────────────────────────────────────
  //  METHOD: load()
  //
  //  Called once at app startup inside main().
  //
  //  Loads the saved theme setting from SharedPreferences
  //  and updates the internal controller state.
  //
  //  notifyListeners() causes the entire UI to rebuild
  //  using the correct theme before the first frame is shown.
  // ─────────────────────────────────────────────────────────────
  //
  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();

    // Convert stored string back to enum
    _mode = AppThemeModeKey.fromKey(sp.getString(_prefsKey));

    // Update all listeners (MaterialApp listens through AnimatedBuilder)
    notifyListeners();
  }

  //
  // ─────────────────────────────────────────────────────────────
  //  METHOD: setMode()
  //
  //  Called when the user changes the theme in ProfilePage.
  //
  //  1. Updates the internal theme value
  //  2. Notifies listeners so the app instantly updates
  //  3. Saves the setting to SharedPreferences for persistence
  // ─────────────────────────────────────────────────────────────
  //
  Future<void> setMode(AppThemeMode m) async {
    _mode = m;

    // Notify all widgets that rely on the theme
    notifyListeners();

    // Save theme choice for next app launch
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_prefsKey, m.key);
  }

  //
  // ─────────────────────────────────────────────────────────────
  //  LIGHT THEME
  //
  //  The theme used when the user selects "Light" mode
  //  or when using system theme if the OS is in light mode.
  //
  //  You can customize colorSchemeSeed, font settings, etc.
  // ─────────────────────────────────────────────────────────────
  //
  ThemeData get lightTheme => ThemeData(
        useMaterial3: true,                  // Enables Material Design 3
        colorSchemeSeed: Colors.deepPurple,  // Main theme color
        brightness: Brightness.light,        // Light mode colors
      );

  //
  // ─────────────────────────────────────────────────────────────
  //  DARK THEME
  //
  //  The theme used when the user selects "Dark" mode
  //  or when using system theme if the OS is in dark mode.
  //
  //  You can theme this independently if you want a unique dark mode look.
  // ─────────────────────────────────────────────────────────────
  //
  ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.dark,
      );
}
