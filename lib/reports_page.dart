import 'package:flutter/material.dart';
import 'database_helper.dart';

//
// ─────────────────────────────────────────────────────────────
//  ENUM: ReportMode
//
//  Purpose:
//    • Represents which type of rows the report should show:
//        - expenses: only expense rows
//        - payments: only payment rows
//        - both    : combined expenses + payments
// ─────────────────────────────────────────────────────────────
//
enum ReportMode { expenses, payments, both }

//
// ─────────────────────────────────────────────────────────────
//  WIDGET: ReportsPage
//
//  Purpose:
//    • Opened from the drawer ("Reports").
//    • Lets the user:
//        - Choose a specific card or "All cards"
//        - Choose whether to see expenses, payments, or both
//        - View a combined, chronological history list
//
//  Data Strategy:
//    • Load all cards, all expenses, and all payments once
//    • Filter in memory each time the user changes filters
// ─────────────────────────────────────────────────────────────
//
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

//
// ─────────────────────────────────────────────────────────────
//  STATE: _ReportsPageState
//
//  Responsibilities:
//    • Fetch all cards, expenses, and payments from DatabaseHelper
//    • Keep track of:
//        - Selected card (or all cards)
//        - Report mode (expenses / payments / both)
//    • Build a combined list of entries for the ListView
// ─────────────────────────────────────────────────────────────
//
class _ReportsPageState extends State<ReportsPage> {
  // All cards from the database; used for dropdown + labels.
  List<Map<String, dynamic>> _cards = [];

  // All expenses and all payments from the database.
  List<Map<String, dynamic>> _allExpenses = [];
  List<Map<String, dynamic>> _allPayments = [];

  // Currently selected card id for filtering (null means "All cards").
  int? _selectedCardId;

  // Currently selected report mode.
  ReportMode _mode = ReportMode.expenses;

  // True while we are still loading from the database.
  bool _loading = true;

  //
  // ─────────────────────────────────────────
  //  initState()
  //
  //  Loads cards, expenses, and payments when the page first opens.
// ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _loadData()
  //
  //  Purpose:
  //    • Ask DatabaseHelper for:
  //        - all cards
  //        - all expenses
  //        - all payments
  //    • Store them in state and hide the loading spinner
// ─────────────────────────────────────────
  Future<void> _loadData() async {
    final helper = DatabaseHelper.instance;
    final cards = await helper.getAllCards();
    final expenses = await helper.getAllExpenses();
    final payments = await helper.getAllPayments();

    if (!mounted) return;
    setState(() {
      _cards = cards;
      _allExpenses = expenses;
      _allPayments = payments;
      _loading = false;
    });
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _cardLabel()
  //
  //  Purpose:
  //    • Returns a friendly label like:
  //        "Chase Freedom •••• 1234"
  //      or just the name if last4 is missing.
// ─────────────────────────────────────────
  String _cardLabel(Map<String, dynamic> card) {
    final name = card['name'] as String? ?? '';
    final last4 = card['last4'] as String? ?? '';
    if (last4.isEmpty) return name;
    return '$name •••• $last4';
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _formatDate()
  //
  //  Purpose:
  //    • Takes a full ISO string like "2025-02-14T12:34:56.000Z"
  //      and returns just "2025-02-14" for compact display.
// ─────────────────────────────────────────
  String _formatDate(String raw) {
    if (raw.length >= 10) return raw.substring(0, 10);
    return raw;
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _buildReportEntries()
  //
  //  Purpose:
  //    • Combines expenses and/or payments into a single list
  //      according to:
  //        - _mode (expenses / payments / both)
  //        - _selectedCardId (specific card or all cards)
  //    • Each entry is a Map with fields:
  //        - kind: 'expense' or 'payment'
  //        - amount: double
  //        - date: ISO string
  //        - cardLabel: string
  //        - category (for expenses only, may be empty)
  //        - note (optional)
// ─────────────────────────────────────────
  List<Map<String, dynamic>> _buildReportEntries() {
    // Lookup map: card id → label
    final Map<int, String> cardLabels = {
      for (final c in _cards) (c['id'] as int): _cardLabel(c),
    };

    final entries = <Map<String, dynamic>>[];

    // Local helper: decides whether a given cardId passes the dropdown filter.
    bool includeCard(int cardId) {
      if (_selectedCardId == null) return true; // null = all cards
      return cardId == _selectedCardId;
    }

    // Add expense rows (if mode includes expenses).
    if (_mode == ReportMode.expenses || _mode == ReportMode.both) {
      for (final row in _allExpenses) {
        final cardId = row['cardId'] as int;
        if (!includeCard(cardId)) continue;

        entries.add({
          'kind': 'expense',
          'amount': (row['amount'] as num?)?.toDouble() ?? 0.0,
          'date': row['date'] as String? ?? '',
          'cardLabel': cardLabels[cardId] ?? 'Card $cardId',
          'category': row['category'] as String? ?? '',
          'note': row['note'] as String? ?? '',
        });
      }
    }

    // Add payment rows (if mode includes payments).
    if (_mode == ReportMode.payments || _mode == ReportMode.both) {
      for (final row in _allPayments) {
        final cardId = row['cardId'] as int;
        if (!includeCard(cardId)) continue;

        entries.add({
          'kind': 'payment',
          'amount': (row['amount'] as num?)?.toDouble() ?? 0.0,
          'date': row['date'] as String? ?? '',
          'cardLabel': cardLabels[cardId] ?? 'Card $cardId',
          'note': row['note'] as String? ?? '',
        });
      }
    }

    // Sort combined list so newest dates appear first.
    // (We rely on ISO date string ordering here.)
    entries.sort((a, b) {
      final da = a['date'] as String;
      final db = b['date'] as String;
      return db.compareTo(da); // descending
    });

    return entries;
  }

  //
  // ─────────────────────────────────────────
  //  UI LAYOUT
  //
  //  States:
  //    • Loading:
  //        - Centered CircularProgressIndicator
  //
  //    • No cards:
  //        - Message prompting user to add a card first
  //
  //    • Normal:
  //        - Top: explanatory text
  //        - Filters:
  //            - Card dropdown ("All cards" or specific card)
  //            - SegmentedButton for mode: Expenses / Payments / Both
  //        - Bottom: Expanded ListView showing combined entries
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
              ? const Center(
                  child: Text('No cards found. Add a card first.'),
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Short description at the top.
                      Text(
                        'Use this screen to see expenses, payments, or both '
                        'for a single card or for all cards together.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),

                      // ───── Card filter dropdown ─────
                      DropdownButtonFormField<int?>(
                        decoration: const InputDecoration(
                          labelText: 'Card',
                        ),
                        initialValue: _selectedCardId,
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('All cards'),
                          ),
                          ..._cards.map(
                            (card) => DropdownMenuItem<int?>(
                              value: card['id'] as int,
                              child: Text(_cardLabel(card)),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedCardId = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // ───── Mode selection (Expenses / Payments / Both) ─────
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Show',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<ReportMode>(
                        segments: const [
                          ButtonSegment(
                            value: ReportMode.expenses,
                            label: Text('Expenses'),
                            icon: Icon(Icons.shopping_cart_outlined),
                          ),
                          ButtonSegment(
                            value: ReportMode.payments,
                            label: Text('Payments'),
                            icon: Icon(Icons.payments_outlined),
                          ),
                          ButtonSegment(
                            value: ReportMode.both,
                            label: Text('Both'),
                            icon: Icon(Icons.swap_vert),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: (selection) {
                          setState(() {
                            _mode = selection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // ───── Report list ─────
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final entries = _buildReportEntries();
                            if (entries.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No matching expenses or payments for this selection.',
                                  textAlign: TextAlign.center,
                                ),
                              );
                            }

                            return ListView.separated(
                              itemCount: entries.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 0),
                              itemBuilder: (context, index) {
                                final entry = entries[index];
                                final kind = entry['kind'] as String;
                                final amount =
                                    (entry['amount'] as num?)?.toDouble() ?? 0.0;
                                final dateRaw = entry['date'] as String? ?? '';
                                final date = _formatDate(dateRaw);
                                final cardLabel =
                                    entry['cardLabel'] as String? ?? '';
                                final note =
                                    entry['note'] as String? ?? '';
                                final category =
                                    entry['category'] as String? ?? '';

                                // Pick icon + label based on kind.
                                IconData icon;
                                String typeLabel;
                                if (kind == 'expense') {
                                  icon = Icons.shopping_cart_outlined;
                                  typeLabel = 'Expense';
                                } else {
                                  icon = Icons.payments_outlined;
                                  typeLabel = 'Payment';
                                }

                                // Build subtitle lines.
                                final subtitleLines = <String>[];
                                subtitleLines.add('$typeLabel on $date');
                                subtitleLines.add('Card: $cardLabel');
                                if (category.isNotEmpty) {
                                  subtitleLines.add('Category: $category');
                                }
                                if (note.isNotEmpty) {
                                  subtitleLines.add('Note: $note');
                                }

                                return ListTile(
                                  leading: Icon(icon),
                                  title: Text(
                                    '\$${amount.toStringAsFixed(2)}',
                                  ),
                                  subtitle: Text(
                                    subtitleLines.join('\n'),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
