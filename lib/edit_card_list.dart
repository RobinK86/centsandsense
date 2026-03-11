import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'edit_card.dart';

//
// ─────────────────────────────────────────────────────────────────────────────
//  WIDGET: EditCardsListPage
//
//  Purpose:
//    • Displays a list of every card stored in the database
//    • Allows the user to tap on any card to edit or delete it
//    • Refreshes automatically after a card is updated or removed
//
//  Navigation:
//    This page is reached from the drawer option "Edit Existing Card"
// ─────────────────────────────────────────────────────────────────────────────
//
class EditCardsListPage extends StatefulWidget {
  const EditCardsListPage({super.key});

  @override
  State<EditCardsListPage> createState() => _EditCardsListPageState();
}

//
// ─────────────────────────────────────────────────────────────────────────────
//  STATE: _EditCardsListPageState
//
//  Responsibilities:
//    • Load all cards using DatabaseHelper.getAll()
//    • Show a loading spinner while fetching data
//    • Refresh the list when pull-down refresh is used
//    • Navigate to EditCardPage and refresh when changes occur
//
//  Design:
//    - Uses FutureBuilder to avoid storing card lists in state
//    - RefreshIndicator allows pull-down reload
// ─────────────────────────────────────────────────────────────────────────────
//
class _EditCardsListPageState extends State<EditCardsListPage> {
  
  //
  // ─────────────────────────────────────────────────────────────────────────
  //  METHOD: _refresh()
  //
  //  Purpose:
  //    • Forces a rebuild of the widget
  //    • Causes FutureBuilder to run getAll() again
  //
  //  Usage:
  //    - Called after returning from EditCardPage
  //    - Called when the user pulls down on the list (RefreshIndicator)
  // ─────────────────────────────────────────────────────────────────────────
  //
  Future<void> _refresh() async {
    setState(() {});
  }

  //
  // ─────────────────────────────────────────────────────────────────────────
  //  METHOD: _openEdit()
  //
  //  Purpose:
  //    • Opens EditCardPage for the selected card
  //    • Waits for the result (TRUE means card changed)
  //    • Refreshes the list and shows a SnackBar if updated
  //
  //  Inputs:
  //    id → the card ID in the database
  // ─────────────────────────────────────────────────────────────────────────
  //
  Future<void> _openEdit(int id) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditCardPage(cardId: id)),
    );

    // If user saved or deleted the card, refresh this list
    if (changed == true) {
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Card updated')),
        );
      }
    }
  }

  //
  // ─────────────────────────────────────────────────────────────────────────
  //  UI LAYOUT
  //
  //  Uses FutureBuilder to fetch all cards each time build() runs.
  //  If still loading → show CircularProgressIndicator.
  //  If no cards exist → show "No cards found".
  //
  //  Otherwise:
  //    • Wraps ListView in a RefreshIndicator for pull-to-refresh
  //    • Displays each card with name, last 4, min payment, and due day
  // ─────────────────────────────────────────────────────────────────────────
  //
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Existing Card')),

      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: DatabaseHelper.instance.getAll(),   // fetch list of cards

        builder: (context, snap) {
          // While waiting for the database → show spinner
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = snap.data ?? [];

          // If there are no cards to edit → show message
          if (items.isEmpty) {
            return const Center(child: Text('No cards found. Add one first.'));
          }

          // Otherwise show the scrollable refreshable list
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 0),

              itemBuilder: (context, i) {
                final row = items[i];

                // Database fields
                final id = row['id'] as int;
                final name = row['name'] as String? ?? '';
                final last4 = row['last4'] as String? ?? '';
                final minAmt = (row['minAmt'] as num?)?.toDouble() ?? 0.0;
                final date = (row['date'] as num?)?.toInt() ?? 1;

                // Append last 4 digits only if they exist
                final last4Label = last4.isNotEmpty ? ' • ****$last4' : '';

                return ListTile(
                  leading: const Icon(Icons.credit_card),

                  // Example: "Chase Freedom • ****1234"
                  title: Text('$name$last4Label'),

                  // Example: "Min $35.00 • Day 12"
                  subtitle: Text(
                    'Min \$${minAmt.toStringAsFixed(2)} • Day $date',
                  ),

                  trailing: const Icon(Icons.chevron_right),

                  // Opens EditCardPage for this card
                  onTap: () => _openEdit(id),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
