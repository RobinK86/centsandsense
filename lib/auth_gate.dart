import 'package:flutter/material.dart';
import 'pin_screen.dart';  
import 'main_page.dart';   

// Removed for Demo since it does not work for emulator
// import 'auth_services.dart';   // biometric/device auth helpers

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Tracks whether the user has passed the PIN check (first factor).
  bool _pinOk = false;

  // Tracks the status of biometric/device authentication (second factor).
  bool _bioDone = false;
  bool _checkingBio = false;
  bool _bioFailed = false;

Future<void> _handlePinSuccess() async {
  // For class demo on the emulator:
  // - Treat PIN as first factor
  // - Consider biometrics "completed" without actually calling local_auth
  setState(() {
    _pinOk = true;
    _checkingBio = false;
    _bioDone = true;
    _bioFailed = false;
  });

  // NOTE: The real biometric code (AuthService.canUseBiometrics /
  // authenticateWithBiometrics) is still in the project, just not
  // executed on the emulator build to avoid plugin crashes.
}


  @override
  Widget build(BuildContext context) {
    // STEP 1: If PIN is not yet approved, show the PIN screen.
    if (!_pinOk) {
      return PinScreen(onPinSuccess: _handlePinSuccess);
    }

    // STEP 2: After PIN success, while biometrics are running, show a loader.
    if (_checkingBio) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // STEP 3: If biometrics failed, show an error with a retry option
    // and a "continue without biometrics" option (optional for class demo).
    if (_bioFailed) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Biometric authentication failed",
                style: TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handlePinSuccess,
                child: const Text("Retry"),
              ),
              TextButton(
                onPressed: () => setState(() => _bioDone = true),
                child: const Text("Continue without biometrics"),
              ),
            ],
          ),
        ),
      );
    }

    // STEP 4: Once biometrics are done (either succeeded or skipped),
    // show the actual home screen with cards and calendar.
    if (_bioDone) {
      return const MainPage();
    }

    // Fallback state: just show a spinner while things settle.
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
