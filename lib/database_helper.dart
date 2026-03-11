import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  // This constant stores the name of the database file so I only have to change it in one place if needed.
  static const _dbName = 'cardInfo.db';

  // This creates a single shared instance of DatabaseHelper that I can reuse anywhere in the app.
  static final DatabaseHelper instance = DatabaseHelper._init();

  // This holds a reference to the opened database so I don’t open it repeatedly.
  static Database? _database;

  // This is the private constructor so other files use `DatabaseHelper.instance` instead of `new`.
  DatabaseHelper._init();

  // This getter opens the database on first use and then returns the same instance afterwards.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB(_dbName);
    return _database!;
  }

  // This method builds the full path to the database file and opens it.
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  // This method creates all the tables the first time the database is created.
  Future _createDB(Database db, int version) async {
    // This table stores basic credit card information for each card.
    await db.execute('''
      CREATE TABLE cardInfo (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        last4 TEXT,
        creditLimit REAL,
        minAmt REAL NOT NULL,
        date INTEGER NOT NULL,
        billingEndDay INTEGER,
        totalDebt REAL NOT NULL DEFAULT 0
      )
    ''');

    // This table stores each individual expense made on a card.
    await db.execute('''
      CREATE TABLE cardExpenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cardId INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category TEXT,
        note TEXT
      )
    ''');

    // This table stores each payment that was made toward a card.
    await db.execute('''
      CREATE TABLE cardPayments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cardId INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        note TEXT
      )
    ''');
  }

  // This method resets the database during development so I can recreate the tables with the new structure.
  Future<void> resetDatabase() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    await deleteDatabase(path);

    // This line forces the database to be recreated using _createDB.
    await database;
  }

  // This method inserts a new card row into the cardInfo table.
  Future<int> insertCard(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('cardInfo', row);
  }

  // This method gets all cards from the cardInfo table for listing on the home screen and edit list.
  Future<List<Map<String, dynamic>>> getAllCards() async {
    final db = await instance.database;
    return await db.query('cardInfo', orderBy: 'name ASC');
  }

  // This method keeps the old name getAll() for backwards compatibility with existing code.
  Future<List<Map<String, dynamic>>> getAll() => getAllCards();

  // This method finds a single card row by its id for editing or showing card details.
  Future<Map<String, dynamic>?> getById(int id) async {
    final db = await database;
    final rows = await db.query(
      'cardInfo',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  // This method updates one card row after the user edits card information.
  Future<int> updateCard(int id, Map<String, dynamic> values) async {
    final db = await database;
    return await db.update(
      'cardInfo',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // This method deletes a card row when the user chooses to remove a card completely.
  Future<int> deleteCard(int id) async {
    final db = await database;
    return await db.delete(
      'cardInfo',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // This method adjusts the totalDebt balance on a card by adding the delta value (can be positive or negative).
  Future<void> adjustCardBalance(int cardId, double delta) async {
    final db = await database;
    final row = await getById(cardId);
    if (row == null) return;

    final current = (row['totalDebt'] as num?)?.toDouble() ?? 0.0;
    final updated = current + delta;

    await db.update(
      'cardInfo',
      {'totalDebt': updated},
      where: 'id = ?',
      whereArgs: [cardId],
    );
  }

  // This method inserts a new expense row and then increases the related card’s balance.
  Future<void> insertExpenseAndUpdateBalance(Map<String, dynamic> row) async {
    final db = await database;
    final cardId = row['cardId'] as int;
    final amount = (row['amount'] as num).toDouble();

    await db.insert('cardExpenses', row);
    await adjustCardBalance(cardId, amount);
  }

  // This method returns all expenses for a specific card so I can show the history.
  Future<List<Map<String, dynamic>>> getExpensesForCard(int cardId) async {
    final db = await database;
    return await db.query(
      'cardExpenses',
      where: 'cardId = ?',
      whereArgs: [cardId],
      orderBy: 'date DESC',
    );
  }

  // This method inserts a new payment row and then decreases the related card’s balance.
  Future<void> insertPaymentAndUpdateBalance(Map<String, dynamic> row) async {
    final db = await database;
    final cardId = row['cardId'] as int;
    final amount = (row['amount'] as num).toDouble();

    await db.insert('cardPayments', row);
    await adjustCardBalance(cardId, -amount);
  }

  // This method returns all payments for a specific card so I can show the payment history.
  Future<List<Map<String, dynamic>>> getPaymentsForCard(int cardId) async {
    final db = await database;
    return await db.query(
      'cardPayments',
      where: 'cardId = ?',
      whereArgs: [cardId],
      orderBy: 'date DESC',
    );
  }

  // This helper method calculates the total of all expense amounts for a card.
  Future<double> totalExpensesForCard(int cardId) async {
    final rows = await getExpensesForCard(cardId);
    double sum = 0;
    for (final r in rows) {
      sum += (r['amount'] as num).toDouble();
    }
    return sum;
  }

  // This helper method calculates the total of all payment amounts for a card.
  Future<double> totalPaymentsForCard(int cardId) async {
    final rows = await getPaymentsForCard(cardId);
    double sum = 0;
    for (final r in rows) {
      sum += (r['amount'] as num).toDouble();
    }
    return sum;
  }

  // This method returns all expense rows for all cards, ordered by date.
  Future<List<Map<String, dynamic>>> getAllExpenses() async {
    final db = await database;
    return await db.query(
      'cardExpenses',
      orderBy: 'date DESC',
    );
  }

  // This method returns all payment rows for all cards, ordered by date.
  Future<List<Map<String, dynamic>>> getAllPayments() async {
    final db = await database;
    return await db.query(
      'cardPayments',
      orderBy: 'date DESC',
    );
  }
}
