import 'package:local_auth/local_auth.dart';

//
// ─────────────────────────────────────────────────────────────
//  CLASS: AuthService
//
//  This class provides a simple interface to the device's
//  biometric authentication system using the local_auth plugin.
//
//  It is used by AuthGate to check:
//    • Whether biometrics are available on the device
//    • Whether the user successfully authenticates using
//      fingerprint, FaceID, or device-level biometrics
//
//  All authentication happens securely inside the OS.
//  The app never sees fingerprint/face data, only a true/false.
// ─────────────────────────────────────────────────────────────
//
class AuthService {
  // A single LocalAuthentication instance used to perform checks.
  // Creates a bridge between Flutter and the device’s native biometric APIs.
  static final LocalAuthentication _auth = LocalAuthentication();

  //
  // ─────────────────────────────────────────────────────────────
  //  METHOD: canUseBiometrics()
  //
  //  Purpose:
  //    - Determines whether the device supports biometric authentication.
  //    - Checks both:
  //        1) Whether biometrics are enrolled / available
  //        2) Whether the device itself supports biometric APIs
  //
  //  Returns:
  //    - true  → biometrics can be used
  //    - false → biometrics unavailable or an exception occurred
  //
  //  Note:
  //    This is used by AuthGate to decide whether to show or skip
  //    the biometric authentication step.
  // ─────────────────────────────────────────────────────────────
  //
  static Future<bool> canUseBiometrics() async {
    try {
      // Whether the user has fingerprints/Face ID enrolled
      final canCheck = await _auth.canCheckBiometrics;

      // Whether the device hardware supports any biometric method
      final supported = await _auth.isDeviceSupported();

      // If either is true, biometrics can be attempted
      return canCheck || supported;
    } catch (_) {
      // If anything goes wrong (emulator, errors, no hardware), return false
      return false;
    }
  }

  //
  // ─────────────────────────────────────────────────────────────
  //  METHOD: authenticateWithBiometrics()
  //
  //  Purpose:
  //    - Prompts the user with the native biometric unlock dialog.
  //    - Relies entirely on the OS (Android/iOS) for authentication.
  //
  //  Behavior on a real device:
  //    • Shows fingerprint prompt
  //    • Or Face ID on supported phones
  //    • Or device PIN fallback (depending on OS settings)
  //
  //  Returns:
  //    - true  → authentication success
  //    - false → authentication failed or canceled
  //
  //  Important:
  //    • No biometric data is ever exposed to your app.
  //    • You ONLY receive a boolean from the OS.
  //
  // ─────────────────────────────────────────────────────────────
  //
  static Future<bool> authenticateWithBiometrics() async {
    try {
      // Launch system authentication dialog
      final bool didAuthenticate = await _auth.authenticate(
        localizedReason: 'Please authenticate to access your budget',

        // No additional options provided.
        // This keeps the API simple and avoids emulator errors.
      );

      // Return the result from the OS
      return didAuthenticate;

    } catch (_) {
      // Any exception (emulator, unsupported device, plugin error)
      // results in a clean false return instead of a crash.
      return false;
    }
  }
}
