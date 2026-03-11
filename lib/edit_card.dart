import 'package:flutter/material.dart';
import 'database_helper.dart';

//
// ─────────────────────────────────────────────────────────────────────────────
//  WIDGET: EditCardPage
//
//  Purpose:
//    • Displays a form pre-filled with an existing card's information
//    • Allows the user to edit name, limit, minimum payment, due day, etc.
//    • Allows the user to delete the card entirely
//    • Saves changes back into the SQLite database through DatabaseHelper
//
//  Navigation:
//    This page is opened from EditCardsListPage via Navigator.push()
//    and returns TRUE when changes were made so the list can refresh.
// ─────────────────────────────────────────────────────────────────────────────
//
class EditCardPage extends StatefulWidget {
  const EditCardPage({super.key, required this.cardId});

  // The ID of the card row in the database to edit.
  final int cardId;

  @override
  State<EditCardPage> createState() => _EditCardPageState();
}

class _EditCardPageState extends State<EditCardPage> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Controllers for each text field
  final _nameController = TextEditingController();
  final _last4Controller = TextEditingController();
  final _limitController = TextEditingController();
  final _minAmtController = TextEditingController();
  final _dayController = TextEditingController();
  final _billingEndController = TextEditingController();
  final _totalController = TextEditingController();

  // Whether the page is still loading the card data from DB
  bool _loading = true;

  //
  // ─────────────────────────────────────────────────────────────────────────────
  //  initState()
  //
  //  Called once when the page loads.
  //  Fetches the card data from SQLite and pre-fills the form.
  // ─────────────────────────────────────────────────────────────────────────────
  //
  @override
  void initState() {
    super.initState();
    _load();
  }

  //
  // ─────────────────────────────────────────────────────────────────────────────
  //  METHOD: _load()
  //
  //  Purpose:
  //    • Retrieves the card row from the database by its ID
  //    • Populates all TextEditingControllers with saved values
  //    • If the card does not exist, closes the screen safely
  //
  //  Notes:
  //    • Certain fields are formatted (e.g., balance → 2 decimals)
  // ─────────────────────────────────────────────────────────────────────────────
  //
  Future<void> _load() async {
    final row = await DatabaseHelper.instance.getById(widget.cardId);
    if (!mounted) return;

    // Card was deleted or not found — close page
    if (row == null) {
      Navigator.pop(context);
      return;
    }

    // Populate form fields from DB row
    _nameController.text = (row['name'] as String?) ?? '';
    _last4Controller.text = (row['last4'] as String?) ?? '';

    _limitController.text =
        ((row['creditLimit'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2);

    _minAmtController.text =
        ((row['minAmt'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2);

    _dayController.text =
        ((row['date'] as num?)?.toInt() ?? 1).toString();

    // Billing end day is optional — blank it if stored as 0
    _billingEndController.text =
        ((row['billingEndDay'] as num?)?.toInt() ?? 0).toString();
    if (_billingEndController.text == '0') {
      _billingEndController.clear();
    }

    _totalController.text =
        ((row['totalDebt'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(2);

    setState(() => _loading = false);
  }

  //
  // ─────────────────────────────────────────────────────────────────────────────
  //  dispose()
  //
  //  Cleans up text controllers to avoid memory leaks.
  // ─────────────────────────────────────────────────────────────────────────────
  //
  @override
  void dispose() {
    _nameController.dispose();
    _last4Controller.dispose();
    _limitController.dispose();
    _minAmtController.dispose();
    _dayController.dispose();
    _billingEndController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  //
  // ─────────────────────────────────────────────────────────────────────────────
  //  METHOD: _save()
  //
  //  Purpose:
  //    • Validates all form fields
  //    • Normalizes all numeric values
  //    • Updates the existing database row using DatabaseHelper.updateCard()
  //    • Pops the screen with TRUE to tell the previous page to refresh
  //
  //  Input validation:
  //    • credit limit >= 0
  //    • minimum payment >= 0
  //    • due day (1–31)
  //    • billing end day (optional, but must be 1–31)
  //    • total debt >= 0
  // ─────────────────────────────────────────────────────────────────────────────
  //
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final limit = double.tryParse(_limitController.text.trim());
    final minAmt = double.tryParse(_minAmtController.text.trim());
    final day = int.tryParse(_dayController.text.trim());
    final billingEndDay = _billingEndController.text.trim().isEmpty
        ? null
        : int.tryParse(_billingEndController.text.trim());
    final total = double.tryParse(_totalController.text.trim());

    // Field-level validation with SnackBars for clarity
    if (limit == null || limit < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid credit limit')),
      );
      return;
    }
    if (minAmt == null || minAmt < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid minimum payment')),
      );
      return;
    }
    if (day == null || day < 1 || day > 31) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Day must be 1–31')),
      );
      return;
    }
    if (billingEndDay != null && (billingEndDay < 1 || billingEndDay > 31)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Billing end day must be 1–31')),
      );
      return;
    }
    if (total == null || total < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid total balance')),
      );
      return;
    }

    // Update the existing card
    await DatabaseHelper.instance.updateCard(widget.cardId, {
      'name': _nameController.text.trim(),
      'last4': _last4Controller.text.trim(),
      'creditLimit': limit,
      'minAmt': minAmt,
      'date': day,
      'billingEndDay': billingEndDay,
      'totalDebt': total,
    });

    // Return TRUE → parent page refreshes automatically
    if (mounted) Navigator.pop(context, true);
  }

  //
  // ─────────────────────────────────────────────────────────────────────────────
  //  METHOD: _confirmDelete()
  //
  //  Purpose:
  //    • Shows a confirmation dialog before deleting the card
  //    • If the user selects "Delete", the card is removed from DB
  //    • Pops the screen with TRUE to refresh the previous page
  //
  //  Safety:
  //    • Uses a modal AlertDialog so the user cannot delete by mistake
  // ─────────────────────────────────────────────────────────────────────────────
  //
  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete card?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_forever),
            label: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await DatabaseHelper.instance.deleteCard(widget.cardId);
      if (mounted) Navigator.pop(context, true);
    }
  }

  //
  // ─────────────────────────────────────────────────────────────────────────────
  //  UI LAYOUT
  //
  //  The page shows:
  //    • AppBar with delete button
  //    • Loading spinner while fetching DB row
  //    • A scrollable form with all card fields
  //    • A Save button at the bottom
  //
  //  Design:
  //    - Simple Material3 form fields
  //    - Validation messages handled by Form + SnackBars
  // ─────────────────────────────────────────────────────────────────────────────
  //
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Card'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
            tooltip: 'Delete',
          ),
        ],
      ),

      // Show loading indicator while fetching DB data
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // Card Name
                    TextFormField(
                      controller: _nameController,
                      decoration:
                          const InputDecoration(labelText: 'Card Name'),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Enter a card name'
                              : null,
                    ),

                    // Last 4 digits (optional)
                    TextFormField(
                      controller: _last4Controller,
                      decoration: const InputDecoration(
                        labelText: 'Last 4 digits (optional)',
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                    ),

                    // Credit Limit
                    TextFormField(
                      controller: _limitController,
                      decoration: const InputDecoration(
                        labelText: 'Credit Limit (e.g. 2000.00)',
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Enter a credit limit'
                              : null,
                    ),

                    // Minimum Payment
                    TextFormField(
                      controller: _minAmtController,
                      decoration: const InputDecoration(
                        labelText: 'Minimum Payment',
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Enter a minimum payment'
                              : null,
                    ),

                    // Due Day (1–31)
                    TextFormField(
                      controller: _dayController,
                      decoration: const InputDecoration(
                        labelText: 'Due Day of Month (1–31)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Enter a day (1–31)';
                        }
                        final d = int.tryParse(v.trim());
                        if (d == null || d < 1 || d > 31) {
                          return 'Day must be 1–31';
                        }
                        return null;
                      },
                    ),

                    // Billing cycle end day (optional)
                    TextFormField(
                      controller: _billingEndController,
                      decoration: const InputDecoration(
                        labelText: 'Billing Cycle End Day (optional)',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(),
                    ),

                    // Total debt
                    TextFormField(
                      controller: _totalController,
                      decoration: const InputDecoration(
                        labelText: 'Current Balance / Total Debt',
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Enter total balance'
                              : null,
                    ),

                    const SizedBox(height: 16),

                    // Save button
                    FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save),
                      label: const Text('Save Changes'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
