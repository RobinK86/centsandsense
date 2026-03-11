import 'package:shared_preferences/shared_preferences.dart';

class UserPrefs {
  // Key used internally in SharedPreferences to store the home window setting.
  static const _keyHomeWindowDays = 'homeWindowDays';

  //
  // ────────────────────────────────────────────────
  //  METHOD: getHomeWindowDays()
  //
  //  Purpose:
  //    • Returns the number of days ahead the home screen should show cards.
  //    • Reads the value from SharedPreferences.
  //    • If the user has never changed this setting, it returns the default: 7.
  //
  //  Usage:
  //    final days = await UserPrefs.getHomeWindowDays();
  // ────────────────────────────────────────────────
  //
  static Future<int> getHomeWindowDays() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHomeWindowDays) ?? 7;
  }

  //
  // ────────────────────────────────────────────────
  //  METHOD: setHomeWindowDays()
  //
  //  Purpose:
  //    • Saves the number of days the user selected for the home screen.
  //    • Stored persistently until the user changes it again.
  //
  //  Usage:
  //    await UserPrefs.setHomeWindowDays(14);
  // ────────────────────────────────────────────────
  //
  static Future<void> setHomeWindowDays(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyHomeWindowDays, value);
  }
}
