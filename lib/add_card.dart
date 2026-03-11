import 'package:flutter/material.dart';
import 'database_helper.dart';

// This stateful widget shows a form so the user can enter details for a new credit card.
class AddCardPage extends StatefulWidget {
  const AddCardPage({super.key});

  @override
  State<AddCardPage> createState() => _AddCardPageState();
}

// This state class holds the form controllers and handles saving the new card.
class _AddCardPageState extends State<AddCardPage> {
  // This key helps me validate the form when the user taps Save.
  final _formKey = GlobalKey<FormState>();

  // These controllers store the text that the user types into each input field.
  final _nameController = TextEditingController();
  final _last4Controller = TextEditingController();
  final _limitController = TextEditingController();
  final _minAmtController = TextEditingController();
  final _dayController = TextEditingController();
  final _billingEndController = TextEditingController();
  final _totalController = TextEditingController();

  // This method disposes the controllers when the widget is removed to free resources.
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

  // This method validates the form and inserts a new card row into the database when Save is pressed.
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final creditLimit = double.tryParse(_limitController.text.trim());
    final minAmt = double.tryParse(_minAmtController.text.trim());
    final day = int.tryParse(_dayController.text.trim());
    final billingEndDay = _billingEndController.text.trim().isEmpty
        ? null
        : int.tryParse(_billingEndController.text.trim());
    final total = double.tryParse(_totalController.text.trim());

    if (creditLimit == null || creditLimit < 0) {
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
        const SnackBar(content: Text('Enter a valid starting balance')),
      );
      return;
    }

    await DatabaseHelper.instance.insertCard({
      'name': _nameController.text.trim(),
      'last4': _last4Controller.text.trim(),
      'creditLimit': creditLimit,
      'minAmt': minAmt,
      'date': day,
      'billingEndDay': billingEndDay,
      'totalDebt': total,
    });

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  // This build method draws the scaffold and the input fields for adding a new card.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Card'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // This field collects the card name (for example “Amazon Card”).
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Card Name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a card name' : null,
              ),
              // This field stores the last 4 digits so the user can identify the card.
              TextFormField(
                controller: _last4Controller,
                decoration:
                    const InputDecoration(labelText: 'Last 4 digits (optional)'),
                keyboardType: TextInputType.number,
                maxLength: 4,
              ),
              // This field stores the credit limit that is used for the progress bar.
              TextFormField(
                controller: _limitController,
                decoration:
                    const InputDecoration(labelText: 'Credit Limit (e.g. 2000.00)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a credit limit' : null,
              ),
              // This field stores the minimum payment that is due each cycle.
              TextFormField(
                controller: _minAmtController,
                decoration: const InputDecoration(
                    labelText: 'Minimum Payment (e.g. 25.00)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a minimum payment' : null,
              ),
              // This field stores the due day of the month (1–31) for the payment.
              TextFormField(
                controller: _dayController,
                decoration: const InputDecoration(
                    labelText: 'Due Day of Month (1–31)'),
                keyboardType: const TextInputType.numberWithOptions(
                    signed: false, decimal: false),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Enter a due day';
                  }
                  final d = int.tryParse(v.trim());
                  if (d == null || d < 1 || d > 31) {
                    return 'Day must be 1–31';
                  }
                  return null;
                },
              ),
              // This field stores the last day of the billing cycle, if the user wants to track it.
              TextFormField(
                controller: _billingEndController,
                decoration: const InputDecoration(
                    labelText: 'Billing Cycle End Day (optional)'),
                keyboardType: const TextInputType.numberWithOptions(
                    signed: false, decimal: false),
              ),
              // This field stores the current total balance on the card when it is added.
              TextFormField(
                controller: _totalController,
                decoration: const InputDecoration(
                    labelText: 'Current Balance / Total Debt'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter the current balance' : null,
              ),
              const SizedBox(height: 16),
              // This button saves the new card to the database and returns to the previous screen.
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save Card'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
