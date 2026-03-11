// This file defines MainPage, which is the home screen with the calendar
// and the list of cards, plus navigation to all other pages.

import 'package:flutter/material.dart';
import 'profile_page.dart';
import 'database_helper.dart';
import 'add_card.dart';
import 'edit_card_list.dart';
import 'calendar_month.dart';
import 'card_detail_page.dart';
import 'user_prefs.dart';
import 'quick_expense_page.dart';
import 'quick_payment_page.dart';
import 'reports_page.dart';

//
// ─────────────────────────────────────────────────────────────
//  WIDGET: MainPage
//
//  Purpose:
//    • Acts as the primary home screen of the app
//    • Shows a monthly calendar of due dates
//    • Shows a filtered list of cards that are due soon
//    • Provides navigation to Add/Edit pages, Quick Expense/Payment,
//      Reports, and Profile/Settings via the drawer.
//
//  Navigation:
//    • This is the "landing" page after the user passes AuthGate.
// ─────────────────────────────────────────────────────────────
//
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

//
// ─────────────────────────────────────────────────────────────
//  STATE: _MainPageState
//
//  Responsibilities:
//    • Load card data from the database
//    • Load user preferences for how many days ahead to show cards
//    • Coordinate with the CalendarMonth widget so it can be reloaded
//    • Provide navigation to all major sections via the drawer
// ─────────────────────────────────────────────────────────────
//
class _MainPageState extends State<MainPage> {
  // This list holds all card rows from the database for displaying on the home list.
  List<Map<String, dynamic>> _cardInfo = [];

  // This key lets me call reload() on the CalendarMonth widget after data changes.
  final _calendarKey = GlobalKey<CalendarMonthState>();

  // This field stores how many days ahead the home screen will show cards,
  // based on the user’s setting in Profile & Settings.
  int _homeWindowDays = 7;

  //
  // ─────────────────────────────────────────────────────────
  //  initState()
  //
  //  Called once when MainPage is first created.
  //
  //  It:
  //    • Loads saved preferences (home window days)
  //    • Loads the initial list of cards from the database
  // ─────────────────────────────────────────────────────────
  //
  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _refreshCard();
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _loadPrefs()
  //
  //  Purpose:
  //    • Reads the "home window days" from shared preferences
  //    • Updates _homeWindowDays state so the UI shows the correct range
  //
  //  This value controls how far into the future card due dates are
  //  considered "upcoming" for the home list.
  // ─────────────────────────────────────────────────────────
  //
  Future<void> _loadPrefs() async {
    final days = await UserPrefs.getHomeWindowDays();
    if (!mounted) return;
    setState(() {
      _homeWindowDays = days;
    });
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _nextDueDate()
  //
  //  Purpose:
  //    • Given a card's due day (1–31), calculate the next upcoming due date
  //      relative to "today".
  //
  //  Logic:
  //    • Clamp the day to the number of days in the CURRENT month
  //    • Build a date for the current month using that day
  //    • If that day is still in the future or today → use that
  //    • Otherwise → compute the same day in the NEXT month
  //
  //  This is used both for warnings and for filtering visible cards.
  // ─────────────────────────────────────────────────────────
  //
  DateTime _nextDueDate(int dueDay) {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    final clampedDay = dueDay.clamp(1, daysInMonth);
    final thisMonthDue = DateTime(now.year, now.month, clampedDay);

    // If the due date has not passed yet this month, we use this month.
    if (!thisMonthDue.isBefore(DateTime(now.year, now.month, now.day))) {
      return thisMonthDue;
    }

    // Otherwise we compute the due date in the next month.
    final nextMonth = (now.month == 12)
        ? DateTime(now.year + 1, 1, 1)
        : DateTime(now.year, now.month + 1, 1);
    final nextDaysInMonth =
        DateUtils.getDaysInMonth(nextMonth.year, nextMonth.month);
    final nextDay = dueDay.clamp(1, nextDaysInMonth);
    return DateTime(nextMonth.year, nextMonth.month, nextDay);
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _windowLabel()
  //
  //  Purpose:
  //    • Returns a human-readable label describing the current
  //      home window filter, such as:
  //      "Cards due in the next 7 days"
  // ─────────────────────────────────────────────────────────
  //
  String _windowLabel() {
    if (_homeWindowDays == 1) {
      return 'Cards due in the next day';
    }
    return 'Cards due in the next $_homeWindowDays days';
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _dueWarning()
  //
  //  Purpose:
  //    • For a given due day, returns a warning message such as:
  //      "Due today", "Due in 1 day", or "Due in X days"
  //
  //  Behavior:
  //    • If the next due date is outside the configured window,
  //      returns null so no warning is shown.
  // ─────────────────────────────────────────────────────────
  //
  String? _dueWarning(int dueDay) {
    final nextDue = _nextDueDate(dueDay);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = nextDue.difference(today).inDays;

    if (diff < 0 || diff > _homeWindowDays) return null;
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due in 1 day';
    return 'Due in $diff days';
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _refreshCard()
  //
  //  Purpose:
  //    • Loads the full list of cards from the database
  //    • Updates _cardInfo so the home list can rebuild
  //    • Tells the calendar to reload its data as well
  //
  //  This is called:
  //    • When the page first loads
  //    • After adding a card
  //    • After returning from detail / reports / quick pages
  // ─────────────────────────────────────────────────────────
  //
  Future<void> _refreshCard() async {
    final data = await DatabaseHelper.instance.getAllCards();
    setState(() => _cardInfo = data);

    final calState = _calendarKey.currentState;
    if (calState != null) {
      calState.reload();
    }
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _openAddCard()
  //
  //  Purpose:
  //    • Opens AddCardPage for creating a new card
  //    • Waits for the result (true if something changed)
  //    • Refreshes the card list and calendar if a new card was added
  // ─────────────────────────────────────────────────────────
  //
  Future<void> _openAddCard() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddCardPage()),
    );
    if (changed == true) {
      await _refreshCard();
    }
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _openCardDetail()
  //
  //  Purpose:
  //    • Opens CardDetailPage to show transactions for a specific card
  //    • After that page closes, refreshes card data in case balances changed
  // ─────────────────────────────────────────────────────────
  //
  Future<void> _openCardDetail(int cardId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CardDetailPage(cardId: cardId),
      ),
    );
    await _refreshCard();
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _openQuickExpense()
  //
  //  Purpose:
  //    • Opens QuickExpensePage from the drawer
  //    • Closes the drawer first
  //    • If something changed, refreshes the card data
  // ─────────────────────────────────────────────────────────
  //
  Future<void> _openQuickExpense() async {
    Navigator.pop(context);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const QuickExpensePage()),
    );
    if (changed == true) {
      await _refreshCard();
    }
  }

  //
  // ─────────────────────────────────────────────────────────
  //  METHOD: _openQuickPayment()
  //
  //  Purpose:
  //    • Opens QuickPaymentPage from the drawer
  //    • Closes the drawer first
  //    • If something changed, refreshes the card data
  // ─────────────────────────────────────────────────────────
  //
  Future<void> _openQuickPayment() async {
    Navigator.pop(context);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const QuickPaymentPage()),
    );
    if (changed == true) {
      await _refreshCard();
    }
  }

  //
  // ─────────────────────────────────────────────────────────
  //  UI LAYOUT
  //
  //  The build method creates:
  //    • AppBar with title
  //    • Navigation drawer with all major routes
  //    • CalendarMonth at the top
  //    • Label for the "home window" range
  //    • Filtered list of visible cards in an Expanded ListView
  //    • FloatingActionButton to add a new card
  // ─────────────────────────────────────────────────────────
  //
  @override
  Widget build(BuildContext context) {
    // This local list contains only the cards that are due within
    // the user-selected window (e.g., next 7 days).
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final visibleCards = _cardInfo.where((card) {
      final dueDay = (card['date'] as num?)?.toInt() ?? 1;
      final nextDue = _nextDueDate(dueDay);
      final diff = nextDue.difference(today).inDays;
      return diff >= 0 && diff <= _homeWindowDays;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cents & Sensibility'),
        centerTitle: true,
      ),

      // ───── Navigation Drawer ─────
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              // This header acts as a simple title inside the navigation drawer.
              const DrawerHeader(
                child: Text(
                  'Menu',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),

              // Home (closes the drawer and stays on MainPage)
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: const Text('Home'),
                onTap: () => Navigator.pop(context),
              ),

              // Add New Card
              ListTile(
                leading: const Icon(Icons.playlist_add_circle_rounded),
                title: const Text('Add New Card'),
                onTap: () async {
                  Navigator.pop(context);
                  await _openAddCard();
                },
              ),

              // Edit Existing Card
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Existing Card'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EditCardsListPage(),
                    ),
                  );
                },
              ),

              // Quick Add Expense
              ListTile(
                leading: const Icon(Icons.add_shopping_cart_outlined),
                title: const Text('Quick Add Expense'),
                onTap: _openQuickExpense,
              ),

              // Quick Add Payment
              ListTile(
                leading: const Icon(Icons.payments_outlined),
                title: const Text('Quick Add Payment'),
                onTap: _openQuickPayment,
              ),

              // Reports
              ListTile(
                leading: const Icon(Icons.bar_chart_outlined),
                title: const Text('Reports'),
                onTap: () async {
                  Navigator.pop(context);
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReportsPage(),
                    ),
                  );
                  // After closing reports, refresh cards in case balances changed.
                  await _refreshCard();
                },
              ),

              // Profile & Settings (theme + home window days)
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Profile & Settings'),
                onTap: () async {
                  // Close the drawer first.
                  Navigator.pop(context);

                  // Open the profile page and wait until the user comes back.
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfilePage()),
                  );

                  // Reload preferences and card data in case user changed settings.
                  await _loadPrefs();
                  await _refreshCard();
                },
              ),
            ],
          ),
        ),
      ),

      // ───── Main Body ─────
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 8),

            // Calendar comes first so the user sees all due dates for the month.
            CalendarMonth(key: _calendarKey),

            const SizedBox(height: 8),

            // This label sits directly under the calendar and describes the filtered list below.
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _windowLabel(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 4),

            // This expanded section shows the scrollable list of cards and their summaries.
            Expanded(
              child: visibleCards.isEmpty
                  ? const Center(
                      child: Text(
                        'No cards due in this window.\nYou can change the window in Profile & Settings.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: visibleCards.length,
                      itemBuilder: (context, index) {
                        final card = visibleCards[index];
                        final id = card['id'] as int;
                        final name = card['name'] as String? ?? '';
                        final last4 = card['last4'] as String? ?? '';
                        final minAmt =
                            (card['minAmt'] as num?)?.toDouble() ?? 0.0;
                        final date =
                            (card['date'] as num?)?.toInt() ?? 1;
                        final total =
                            (card['totalDebt'] as num?)?.toDouble() ?? 0.0;
                        final limit =
                            (card['creditLimit'] as num?)?.toDouble() ?? 0.0;

                        // Utilization ratio (0–1) for progress bar
                        final ratio =
                            (limit > 0) ? (total / limit).clamp(0.0, 1.0) : 0.0;

                        final warning = _dueWarning(date);

                        // Example: "Chase •••• 1234"
                        final titleText =
                            last4.isEmpty ? name : '$name •••• $last4';

                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            leading: const Icon(Icons.credit_card),
                            title: Text(titleText),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Balance: \$${total.toStringAsFixed(2)}'
                                  ' • Limit: \$${limit.toStringAsFixed(2)}',
                                ),
                                Text(
                                  'Min: \$${minAmt.toStringAsFixed(2)} '
                                  'on the ${DateUtilsX.formatOrdinal(date)}',
                                ),
                                if (warning != null)
                                  Text(
                                    warning,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                const SizedBox(height: 4),
                                LinearProgressIndicator(value: ratio),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _openCardDetail(id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      // This button opens the AddCardPage from the bottom-right corner of the home screen.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddCard,
        icon: const Icon(Icons.add),
        label: const Text('Add Card'),
      ),
    );
  }
}

//
// ─────────────────────────────────────────────────────────────
//  CLASS: DateUtilsX
//
//  Purpose:
//    • A tiny helper for formatting days of the month with
//      "st", "nd", "rd", "th" suffixes.
//    • Used to make due date labels look nicer, e.g., "15th" instead of "15".
// ─────────────────────────────────────────────────────────────
//
class DateUtilsX {
  static String ordinalSuffix(int day) {
    final mod100 = day % 100;
    if (mod100 == 11 || mod100 == 12 || mod100 == 13) {
      return 'th';
    }

    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
  }

  static String formatOrdinal(int day) => '$day${ordinalSuffix(day)}';
}
