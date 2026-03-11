import 'package:shared_preferences/shared_preferences.dart';

class PinService {
  // Default PIN used the first time the app runs.
  static const String _defaultPin = '1234';

  // Key used to store the PIN in SharedPreferences.
  static const String _pinKey = 'user_pin';

  // Internal helper: load the current PIN from storage,
  // falling back to the default if none has been saved yet.
  static Future<String> _getStoredPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey) ?? _defaultPin;
  }

  // This method checks whether the entered PIN matches the stored PIN.
  // It trims whitespace so "1234 " still counts as 1234.
  static Future<bool> validatePinAsync(String input) async {
    final currentPin = await _getStoredPin();
    return input.trim() == currentPin;
  }

  // This method changes the PIN if the old PIN is correct.
  // Returns true on success, false if the old PIN did not match.
  static Future<bool> changePin({
    required String oldPin,
    required String newPin,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final currentPin = await _getStoredPin();

    // Require the correct current PIN before allowing a change.
    if (oldPin.trim() != currentPin) {
      return false;
    }

    // Save the new PIN.
    await prefs.setString(_pinKey, newPin.trim());
    return true;
  }
}
