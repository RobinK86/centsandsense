import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'user_prefs.dart';
import 'pin_screen.dart'; // contains PinScreen + ChangePinScreen

//
// ─────────────────────────────────────────────────────────────
//  WIDGET: ProfilePage
//
//  Purpose:
//    • Central place for user-facing settings.
//    • Controls:
//        - App theme (System / Light / Dark)
//        - How many days ahead the home screen shows upcoming cards
//        - Security: Change the 4-digit unlock PIN
//
//  Navigation:
//    • Opened from the drawer item "Profile & Settings" on MainPage.
// ─────────────────────────────────────────────────────────────
//
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

// This state class stores the selected theme mode and the number of days ahead
// to show cards, and applies changes through controllers and shared preferences.
class _ProfilePageState extends State<ProfilePage> {
  // This field keeps track of which theme mode is currently selected.
  // It starts from whatever the ThemeController is using right now.
  AppThemeMode _mode = ThemeController.instance.mode;

  // This field stores how many days ahead the home screen should show upcoming cards.
  int _homeWindowDays = 7;

  //
  // ─────────────────────────────────────────
  //  initState()
  //
  //  Called when the ProfilePage is first opened.
  //  Here we load the saved "home window days" from shared preferences.
  // ─────────────────────────────────────────
  //
  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _loadPrefs()
  //
  //  Purpose:
  //    • Reads the saved "home window" preference from UserPrefs
  //    • Updates _homeWindowDays so the drop-down reflects the current value
  //
  //  This affects how MainPage filters upcoming cards.
// ─────────────────────────────────────────
  Future<void> _loadPrefs() async {
    final days = await UserPrefs.getHomeWindowDays();
    if (!mounted) return;
    setState(() {
      _homeWindowDays = days;
    });
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _applyTheme()
  //
  //  Purpose:
  //    • Updates the local _mode value so the segmented button shows correctly
  //    • Tells ThemeController to update the app-wide theme
  //    • Shows a SnackBar confirmation to the user
  //
  //  The actual theme application happens inside ThemeController,
//  which notifies listeners and rebuilds MaterialApp.
// ─────────────────────────────────────────
  void _applyTheme(AppThemeMode m) {
    setState(() => _mode = m);
    ThemeController.instance.setMode(m);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Theme updated')),
    );
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _applyHomeWindow()
  //
  //  Purpose:
  //    • Updates the local _homeWindowDays value
  //    • Stores the new value in shared preferences via UserPrefs
  //    • Shows a SnackBar telling the user how many days are now used
  //
  //  MainPage reads this value and uses it to filter which cards are visible.
// ─────────────────────────────────────────
  Future<void> _applyHomeWindow(int days) async {
    setState(() => _homeWindowDays = days);
    await UserPrefs.setHomeWindowDays(days);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Home will show cards due within $days days'),
      ),
    );
  }

  //
  // ─────────────────────────────────────────
  //  UI LAYOUT
  //
  //  The page is a scrolling ListView with four sections:
  //
  //    1) Theme
  //       - System / Light / Dark via SegmentedButton
  //
  //    2) Home Screen Cards
  //       - Dropdown for how many days ahead to show upcoming cards
  //
  //    3) Security
  //       - Button to change the 4-digit PIN (ChangePinScreen)
  //
  //    4) Extras
  //       - Placeholder for future settings
  //
// ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Appearance')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ───── THEME SECTION ─────
          Text(
            'Theme',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          // Segmented button lets the user choose system / light / dark.
          // The selected value is bound to _mode.
          SegmentedButton<AppThemeMode>(
            segments: const [
              ButtonSegment(
                value: AppThemeMode.system,
                label: Text('System'),
              ),
              ButtonSegment(
                value: AppThemeMode.light,
                label: Text('Light'),
              ),
              ButtonSegment(
                value: AppThemeMode.dark,
                label: Text('Dark'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => _applyTheme(s.first),
          ),
          const SizedBox(height: 24),

          // ───── HOME WINDOW SECTION ─────
          Text(
            'Home Screen Cards',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Choose how many days ahead you want to see upcoming card payments on the home screen.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),

          // Dropdown for 3 / 7 / 14 / 30 days
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(
              labelText: 'Show cards due within...',
            ),
            // Use initialValue so it displays the value we loaded.
            initialValue: _homeWindowDays,
            items: const [
              DropdownMenuItem(value: 3, child: Text('3 days')),
              DropdownMenuItem(value: 7, child: Text('7 days')),
              DropdownMenuItem(value: 14, child: Text('14 days')),
              DropdownMenuItem(value: 30, child: Text('30 days')),
            ],
            onChanged: (value) {
              if (value != null) {
                _applyHomeWindow(value);
              }
            },
          ),
          const SizedBox(height: 24),

          // ───── SECURITY / PIN SECTION ─────
          Text(
            'Security',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Update the 4-digit PIN used to unlock your budget app.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),

          // Button that opens ChangePinScreen (from pin_screen.dart).
          // When it returns, we simply continue; no extra state to refresh here.
          ElevatedButton.icon(
            icon: const Icon(Icons.lock_outline),
            label: const Text('Change PIN'),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ChangePinScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // ───── EXTRAS PLACEHOLDER SECTION ─────
          Text(
            'Extras',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Future Updates TBD',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}
