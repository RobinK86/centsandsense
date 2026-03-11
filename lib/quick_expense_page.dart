import 'package:flutter/material.dart';
import 'database_helper.dart';

//
// ─────────────────────────────────────────────────────────────
//  WIDGET: QuickExpensePage
//
//  Purpose:
//    • Opened from the drawer (or from a card detail screen)
//    • Lets the user:
//        - Choose a card from a dropdown
//        - Enter an expense amount
//        - Optionally enter category and note
//        - Save, which inserts the expense and updates the card balance
//
//  Behavior:
//    • If an initialCardId is provided, that card is pre-selected
//    • Returns TRUE via Navigator.pop if a new expense was saved
// ─────────────────────────────────────────────────────────────
//
class QuickExpensePage extends StatefulWidget {
  const QuickExpensePage({super.key, this.initialCardId});

  // This optional field allows the caller to preselect a specific card id.
  final int? initialCardId;

  @override
  State<QuickExpensePage> createState() => _QuickExpensePageState();
}

//
// ─────────────────────────────────────────────────────────────
//  STATE: _QuickExpensePageState
//
//  Responsibilities:
//    • Load all cards from the database
//    • Manage the selected card ID
//    • Hold user input (amount, category, note)
//    • Validate and save the new expense
// ─────────────────────────────────────────────────────────────
//
class _QuickExpensePageState extends State<QuickExpensePage> {
  // This key helps validate the form before saving the expense.
  final _formKey = GlobalKey<FormState>();

  // This list stores all cards pulled from the database so the user can select one.
  List<Map<String, dynamic>> _cards = [];

  // This field stores the id of the selected card from the dropdown.
  int? _selectedCardId;

  // These controllers hold the expense information entered by the user.
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  final _noteController = TextEditingController();

  // This flag shows a spinner until the cards are loaded.
  bool _loading = true;

  //
  // ─────────────────────────────────────────
  //  initState()
  //
  //  Called when the page first opens:
  //    • Loads the list of cards from the database
  //    • Optionally preselects initialCardId (if provided and exists)
// ─────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _loadCards()
  //
  //  Purpose:
  //    • Queries all cards via DatabaseHelper.getAllCards()
  //    • Stores them in _cards for the dropdown
  //    • If initialCardId is provided and present in the list, preselect it
  //
// ─────────────────────────────────────────
  Future<void> _loadCards() async {
    final rows = await DatabaseHelper.instance.getAllCards();
    if (!mounted) return;
    setState(() {
      _cards = rows;
      _loading = false;

      // If an initial card id was provided and still exists, preselect it.
      if (widget.initialCardId != null &&
          _cards.any((c) => c['id'] == widget.initialCardId)) {
        _selectedCardId = widget.initialCardId;
      }
    });
  }

  //
  // ─────────────────────────────────────────
  //  dispose()
  //
  //  Cleans up controllers when the page is removed to avoid leaks.
// ─────────────────────────────────────────
  @override
  void dispose() {
    _amountController.dispose();
    _categoryController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _cardLabel()
  //
  //  Purpose:
  //    • Builds a user-friendly label for a card:
  //      e.g. "Chase Freedom •••• 1234"
  //
// ─────────────────────────────────────────
  String _cardLabel(Map<String, dynamic> card) {
    final name = card['name'] as String? ?? '';
    final last4 = card['last4'] as String? ?? '';
    if (last4.isEmpty) return name;
    return '$name •••• $last4';
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _save()
  //
  //  Purpose:
  //    • Validates the form fields
  //    • Ensures a positive amount and a selected card
  //    • Inserts an expense row and updates the associated card balance
  //      via insertExpenseAndUpdateBalance()
  //    • Pops the screen with TRUE if successful
  //
// ─────────────────────────────────────────
  Future<void> _save() async {
    // Run basic form validators first (e.g., "amount required").
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid expense amount')),
      );
      return;
    }

    if (_selectedCardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a card for this expense')),
      );
      return;
    }

    // Use current timestamp for the expense date.
    final now = DateTime.now().toIso8601String();

    await DatabaseHelper.instance.insertExpenseAndUpdateBalance({
      'cardId': _selectedCardId!,
      'amount': amount,
      'date': now,
      'category': _categoryController.text.trim(),
      'note': _noteController.text.trim(),
    });

    if (!mounted) return;

    // Pop with TRUE so the calling page knows to refresh summaries.
    Navigator.pop(context, true);
  }

  //
  // ─────────────────────────────────────────
  //  UI LAYOUT
  //
  //  If still loading:
  //    • Show a spinner
  //
  //  If there are no cards:
  //    • Show a message "No cards found. Add a card first."
  //
  //  Otherwise:
  //    • Show a form with:
  //        - Card dropdown
  //        - Expense amount (required)
  //        - Category (optional)
  //        - Note (optional)
  //        - Save button
  //
// ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Add Expense'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _cards.isEmpty
              ? const Center(
                  child: Text('No cards found. Add a card first.'),
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      children: [
                        // This field lets the user choose which card the expense belongs to.
                        DropdownButtonFormField<int>(
                          decoration: const InputDecoration(
                            labelText: 'Select Card',
                          ),
                          initialValue: _selectedCardId,
                          items: _cards
                              .map(
                                (card) => DropdownMenuItem<int>(
                                  value: card['id'] as int,
                                  child: Text(_cardLabel(card)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            setState(() => _selectedCardId = value);
                          },
                          validator: (v) =>
                              (v == null) ? 'Please select a card' : null,
                        ),
                        const SizedBox(height: 16),

                        // This field stores how much was spent on this expense.
                        TextFormField(
                          controller: _amountController,
                          decoration: const InputDecoration(
                            labelText: 'Expense Amount (e.g. 45.67)',
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter an amount'
                              : null,
                        ),

                        // This optional field stores the category such as food, gas, or shopping.
                        TextFormField(
                          controller: _categoryController,
                          decoration: const InputDecoration(
                            labelText: 'Category (optional)',
                          ),
                        ),

                        // This optional field stores a short note about the expense.
                        TextFormField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Note (optional)',
                          ),
                        ),
                        const SizedBox(height: 16),

                        // This button saves the expense and updates the card balance.
                        FilledButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save),
                          label: const Text('Save Expense'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
