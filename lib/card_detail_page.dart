import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'quick_expense_page.dart';
import 'quick_payment_page.dart';

// This stateful widget is opened when the user taps a card on the home screen.
class CardDetailPage extends StatefulWidget {
  const CardDetailPage({super.key, required this.cardId});

  // This field stores the id of the card whose details we want to show.
  final int cardId;

  @override
  State<CardDetailPage> createState() => _CardDetailPageState();
}

// This state class loads the card information, expenses, and payments from the database
// and then builds a tabbed view so the user can switch between expense history and payment history.
class _CardDetailPageState extends State<CardDetailPage> {
  // This map will hold the cardInfo row for the selected card.
  Map<String, dynamic>? _card;

  // These lists hold all expenses and payments for the selected card.
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _payments = [];

  // This flag keeps track of whether we are still loading the data from the database.
  bool _loading = true;

  // This method is called when the page is first created and starts loading all card data.
  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  // This method opens the quick expense screen with this card already selected,
  // then reloads the data when the user returns.
  Future<void> _addExpense() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => QuickExpensePage(initialCardId: widget.cardId),
      ),
    );
    if (changed == true) {
      await _loadAll();
    }
  }

  // This method opens the quick payment screen with this card already selected,
  // then reloads the data when the user returns.
  Future<void> _addPayment() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => QuickPaymentPage(initialCardId: widget.cardId),
      ),
    );
    if (changed == true) {
      await _loadAll();
    }
  }

  // This helper method reads the card row, expenses, and payments from the DatabaseHelper.
  Future<void> _loadAll() async {
    final helper = DatabaseHelper.instance;

    final cardRow = await helper.getById(widget.cardId);
    final expenses = await helper.getExpensesForCard(widget.cardId);
    final payments = await helper.getPaymentsForCard(widget.cardId);

    if (!mounted) return;

    setState(() {
      _card = cardRow;
      _expenses = expenses;
      _payments = payments;
      _loading = false;
    });
  }

  // This helper formats an ISO date string (YYYY-MM-DD...) into just YYYY-MM-DD for display.
  String _formatDate(String raw) {
    if (raw.length >= 10) {
      return raw.substring(0, 10);
    }
    return raw;
  }

  // This helper builds a summary card at the top that shows the key details about the selected card.
  Widget _buildSummaryCard(BuildContext context) {
    if (_card == null) {
      return const Text('Card not found.');
    }

    final name = _card!['name'] as String? ?? '';
    final last4 = _card!['last4'] as String? ?? '';
    final limit = (_card!['creditLimit'] as num?)?.toDouble() ?? 0.0;
    final balance = (_card!['totalDebt'] as num?)?.toDouble() ?? 0.0;
    final minAmt = (_card!['minAmt'] as num?)?.toDouble() ?? 0.0;
    final dueDay = (_card!['date'] as num?)?.toInt() ?? 1;
    final billingEnd = (_card!['billingEndDay'] as num?)?.toInt();

    final titleText = last4.isEmpty ? name : '$name •••• $last4';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // This text shows the main card name and last 4 digits if available.
            Text(
              titleText,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            // This line shows the balance and limit amounts.
            Text(
              'Balance: \$${balance.toStringAsFixed(2)} • '
              'Limit: \$${limit.toStringAsFixed(2)}',
            ),
            // This line shows the minimum payment and the due day of the month.
            Text(
              'Minimum Payment: \$${minAmt.toStringAsFixed(2)} on day $dueDay',
            ),
            // This optional line shows the billing cycle end day if one was entered.
            if (billingEnd != null)
              Text('Billing cycle ends on day $billingEnd'),
          ],
        ),
      ),
    );
  }

  // This helper builds the list of expense items using ListView and ListTile.
  Widget _buildExpensesTab(BuildContext context) {
    if (_expenses.isEmpty) {
      return const Center(
        child: Text('No expenses recorded for this card yet.'),
      );
    }
    return ListView.separated(
      itemCount: _expenses.length,
      separatorBuilder: (_, __) => const Divider(height: 0),
      itemBuilder: (context, index) {
        final row = _expenses[index];
        final amount = (row['amount'] as num?)?.toDouble() ?? 0.0;
        final dateRaw = row['date'] as String? ?? '';
        final date = _formatDate(dateRaw);
        final category = row['category'] as String? ?? '';
        final note = row['note'] as String? ?? '';

        final subtitleLines = <String>[];
        subtitleLines.add('On $date');
        if (category.isNotEmpty) {
          subtitleLines.add('Category: $category');
        }
        if (note.isNotEmpty) {
          subtitleLines.add('Note: $note');
        }

        return ListTile(
          leading: const Icon(Icons.shopping_cart_outlined),
          title: Text('\$${amount.toStringAsFixed(2)}'),
          subtitle: Text(subtitleLines.join('\n')),
        );
      },
    );
  }

  // This helper builds the list of payment items using ListView and ListTile.
  Widget _buildPaymentsTab(BuildContext context) {
    if (_payments.isEmpty) {
      return const Center(
        child: Text('No payments recorded for this card yet.'),
      );
    }
    return ListView.separated(
      itemCount: _payments.length,
      separatorBuilder: (_, __) => const Divider(height: 0),
      itemBuilder: (context, index) {
        final row = _payments[index];
        final amount = (row['amount'] as num?)?.toDouble() ?? 0.0;
        final dateRaw = row['date'] as String? ?? '';
        final date = _formatDate(dateRaw);
        final note = row['note'] as String? ?? '';

        final subtitleLines = <String>[];
        subtitleLines.add('On $date');
        if (note.isNotEmpty) {
          subtitleLines.add('Note: $note');
        }

        return ListTile(
          leading: const Icon(Icons.payments_outlined),
          title: Text('\$${amount.toStringAsFixed(2)}'),
          subtitle: Text(subtitleLines.join('\n')),
        );
      },
    );
  }

  // This build method shows the card summary at the top and a tab bar with
  // separate expense and payment history for the selected card.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Card Details'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _card == null
              ? const Center(child: Text('Card not found.'))
              : DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      // This widget shows the summary card with balance, limit, and due day.
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildSummaryCard(context),
                      ),
                      // This row provides quick actions to add a new expense or payment
                      // for this specific card without going back to the drawer.
                      Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _addExpense,
                                icon: const Icon(Icons.add_shopping_cart),
                                label: const Text('Add Expense'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _addPayment,
                                icon: const Icon(Icons.payments_outlined),
                                label: const Text('Add Payment'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // This TabBar lets the user switch between expense list and payment list.
                      const TabBar(
                        tabs: [
                          Tab(icon: Icon(Icons.shopping_cart_outlined), text: 'Expenses'),
                          Tab(icon: Icon(Icons.payments_outlined), text: 'Payments'),
                        ],
                      ),
                      // This Expanded widget shows the currently selected tab's list view.
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildExpensesTab(context),
                            _buildPaymentsTab(context),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
