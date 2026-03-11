import 'package:flutter/material.dart';
import 'pin_service.dart';

//
// ────────────────────────────────────────────────
// 1) PIN ENTRY SCREEN (LOCK SCREEN)
// ────────────────────────────────────────────────
//
// This screen is shown first by AuthGate.
// The user must enter the correct 4-digit PIN before the app continues.
// On success, we call onPinSuccess(), which lets AuthGate move on
// to biometrics (on a real device) or straight into MainPage.
//

class PinScreen extends StatefulWidget {
  // Callback that is invoked when the PIN is verified successfully.
  final VoidCallback onPinSuccess;

  const PinScreen({
    super.key,
    required this.onPinSuccess,
  });

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  // Controller for the PIN input field.
  final _controller = TextEditingController();

  // Holds an error message if the PIN is wrong; shown under the TextField.
  String? _errorText;

  // Shows a loading spinner while the PIN is being checked.
  bool _checking = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _checkPin()
  //
  //  Purpose:
  //    • Reads the entered PIN
  //    • Calls PinService.validatePinAsync() to check if it is correct
  //    • Shows an error if incorrect
  //    • Calls onPinSuccess() if correct (letting AuthGate proceed)
  //
  //  Notes:
  //    • Uses _checking to disable the button and show a spinner
  // ─────────────────────────────────────────
  //
  Future<void> _checkPin() async {
    setState(() {
      _checking = true;
      _errorText = null;
    });

    final ok = await PinService.validatePinAsync(_controller.text);

    if (!mounted) return;

    if (ok) {
      // Notify AuthGate that the PIN step succeeded.
      widget.onPinSuccess();
    } else {
      // Show error message under the TextField.
      setState(() {
        _errorText = "Incorrect PIN. Try again.";
      });
    }

    setState(() => _checking = false);
  }

  //
  // ─────────────────────────────────────────
  //  UI LAYOUT (PIN LOCK SCREEN)
  //
  //  Layout:
  //    • Centered column with title, PIN field, and Unlock button
  //    • TextField hides the input (obscureText = true)
  //    • Uses a fixed max width so it looks good on larger screens
  // ─────────────────────────────────────────
  //
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Enter Passcode",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // PIN input field
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                obscureText: true,         // hides the digits
                maxLength: 4,              // exactly 4 digits
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  counterText: "",
                  border: const OutlineInputBorder(),
                  errorText: _errorText,    // shows error message when wrong
                ),
                onSubmitted: (_) => _checkPin(), // Enter key triggers check
              ),

              const SizedBox(height: 16),

              // Show spinner while checking, otherwise show Unlock button.
              _checking
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _checkPin,
                      child: const Text("Unlock"),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

//
// ────────────────────────────────────────────────
// 2) CHANGE PIN SCREEN (ADMIN / SETTINGS SCREEN)
// ────────────────────────────────────────────────
//
// This screen is used from Profile/Settings (or any admin area)
// to let the user change the PIN.
//
// Flow:
//   • User enters current PIN
//   • User enters new 4-digit PIN twice
//   • We validate fields locally
//   • Then call PinService.changePin() to update storage
//

class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  // Controllers for text fields: old, new, confirmation.
  final _oldPin = TextEditingController();
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();

  // Error message shown under the inputs if something goes wrong.
  String? _error;

  // Whether we are currently saving / calling the service.
  bool _saving = false;

  @override
  void dispose() {
    _oldPin.dispose();
    _newPin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _save()
  //
  //  Purpose:
  //    • Validates:
  //        - All fields filled
  //        - New PIN is exactly 4 digits
  //        - New PIN matches confirmation
  //    • Calls PinService.changePin() with old + new PIN
  //    • Shows error if current PIN is wrong
  //    • Shows success SnackBar and closes the screen if successful
  // ─────────────────────────────────────────
  //
  Future<void> _save() async {
    final oldP = _oldPin.text.trim();
    final newP = _newPin.text.trim();
    final confirmP = _confirmPin.text.trim();

    // Basic validation: all fields present
    if (oldP.isEmpty || newP.isEmpty || confirmP.isEmpty) {
      setState(() => _error = "All fields are required.");
      return;
    }

    // New PIN must be exactly 4 digits (no letters or symbols)
    if (newP.length != 4 || int.tryParse(newP) == null) {
      setState(() => _error = "New PIN must be exactly 4 digits.");
      return;
    }

    // New PIN and confirmation must match
    if (newP != confirmP) {
      setState(() => _error = "New PIN and confirmation do not match.");
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    // Ask PinService to change the PIN (this checks current PIN too).
    final ok = await PinService.changePin(oldPin: oldP, newPin: newP);

    if (!mounted) return;

    // If current PIN was incorrect, show error and stop.
    if (!ok) {
      setState(() {
        _saving = false;
        _error = "Current PIN is incorrect.";
      });
      return;
    }

    // Success: show a short confirmation, then go back.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("PIN updated successfully.")),
    );

    Navigator.pop(context);
  }

  //
  // ─────────────────────────────────────────
  //  UI LAYOUT (CHANGE PIN SCREEN)
  //
  //  Layout:
  //    • AppBar with title
  //    • Three PIN fields:
  //        - Current PIN
  //        - New PIN
  //        - Confirm New PIN
  //    • Error text (if any)
  //    • Save button or loading spinner while saving
  // ─────────────────────────────────────────
  //
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Change PIN")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Current PIN
            TextField(
              controller: _oldPin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: "Current PIN",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // New PIN
            TextField(
              controller: _newPin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: "New PIN",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Confirm New PIN
            TextField(
              controller: _confirmPin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: "Confirm New PIN",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Error message, if any
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),

            const SizedBox(height: 16),

            // Show spinner while saving, or the Save button.
            _saving
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _save,
                    child: const Text("Save PIN"),
                  ),
          ],
        ),
      ),
    );
  }
}
