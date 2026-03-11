import 'package:flutter/material.dart';
import 'database_helper.dart';

//
// ─────────────────────────────────────────────────────────────
//  WIDGET: QuickPaymentPage
//
//  Purpose:
//    • Fast entry screen for recording a payment on any card.
//    • Opens from the drawer or from CardDetailPage.
//    • Allows:
//        - Selecting a card
//        - Entering a payment amount
//        - Optional note
//        - Saving, which inserts a payment row AND updates the card balance
//
//  Behavior:
//    • If initialCardId is passed, that card is preselected.
//    • Returns TRUE via Navigator.pop if a payment was saved.
// ─────────────────────────────────────────────────────────────
//
class QuickPaymentPage extends StatefulWidget {
  const QuickPaymentPage({super.key, this.initialCardId});

  // Allows caller to preselect a card by its id.
  final int? initialCardId;

  @override
  State<QuickPaymentPage> createState() => _QuickPaymentPageState();
}

//
// ─────────────────────────────────────────────────────────────
//  STATE: _QuickPaymentPageState
//
//  Responsibilities:
//    • Load list of cards from database
//    • Manage selectedCardId
//    • Hold user input for amount + note
//    • Validate and save new payment
// ─────────────────────────────────────────────────────────────
//
class _QuickPaymentPageState extends State<QuickPaymentPage> {
  // Validates the form before saving.
  final _formKey = GlobalKey<FormState>();

  // All cards retrieved from database.
  List<Map<String, dynamic>> _cards = [];

  // Selected card ID from dropdown.
  int? _selectedCardId;

  // Inputs for the payment entry fields.
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  // Displays progress spinner until cards load.
  bool _loading = true;

  //
  // ─────────────────────────────────────────
  //  initState()
  //
  //  Loads card list and sets initial selection if provided.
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
  //    • Fetch all cards from DatabaseHelper.getAllCards()
  //    • Store them for the dropdown
  //    • If initialCardId is present and found, preselect it
  // ─────────────────────────────────────────
  Future<void> _loadCards() async {
    final rows = await DatabaseHelper.instance.getAllCards();
    if (!mounted) return;
    setState(() {
      _cards = rows;
      _loading = false;

      // Preselect an initial card if it exists.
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
  //  Cleans up text controllers.
  // ─────────────────────────────────────────
  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  //
  // ─────────────────────────────────────────
  //  METHOD: _cardLabel()
  //
  //  Purpose:
  //    • Creates a human-readable label for the card dropdown
  //      Example: "Discover •••• 4455"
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
  //    • Validate form inputs
  //    • Ensure positive amount
  //    • Ensure a card is selected
  //    • Insert payment record
  //    • Update card balance (subtract payment)
  //    • Pop page with TRUE so caller knows to refresh
  // ─────────────────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid payment amount')),
      );
      return;
    }

    if (_selectedCardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a card for this payment')),
      );
      return;
    }

    final now = DateTime.now().toIso8601String();

    await DatabaseHelper.instance.insertPaymentAndUpdateBalance({
      'cardId': _selectedCardId!,
      'amount': amount,
      'date': now,
      'note': _noteController.text.trim(),
    });

    if (!mounted) return;

    // Pop with TRUE → parent should refresh the card list.
    Navigator.pop(context, true);
  }

  //
  // ─────────────────────────────────────────
  //  UI LAYOUT
  //
  //  Loading:
  //    • Show spinner
  //
  //  No cards:
  //    • Show “No cards found”
  //
  //  Normal:
  //    • Card selector
  //    • Payment amount
  //    • Optional note
  //    • Save button
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Add Payment'),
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
                        // Dropdown for selecting a card.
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

                        // Payment amount entry.
                        TextFormField(
                          controller: _amountController,
                          decoration: const InputDecoration(
                            labelText: 'Payment Amount (e.g. 50.00)',
                          ),
                          keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter an amount'
                              : null,
                        ),

                        // Optional payment note.
                        TextFormField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Note (optional)',
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Save button that triggers _save().
                        FilledButton.icon(
                          onPressed: _save,
                          icon: const Icon(Icons.save),
                          label: const Text('Save Payment'),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
