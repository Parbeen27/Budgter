import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'moneywise.db');

    return await openDatabase(
      path,
      version: 5, // Increment version for migration
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        age INTEGER,
        salary REAL,
        initialMoney REAL DEFAULT 0.0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        category TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE group_expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        members TEXT NOT NULL,
        paidBy TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE loans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        person TEXT NOT NULL,
        amount REAL NOT NULL,
        dueDate TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add category column to transactions table
      await db.execute('ALTER TABLE transactions ADD COLUMN category TEXT');
    }
    if (oldVersion < 3) {
      // Add paidBy column to group_expenses table
      await db.execute('ALTER TABLE group_expenses ADD COLUMN paidBy TEXT NOT NULL DEFAULT ""');
    }
    if (oldVersion < 4) {
      // Add initialMoney column to users table
      await db.execute('ALTER TABLE users ADD COLUMN initialMoney REAL DEFAULT 0.0');
    }
    if (oldVersion < 5) {
      // Add member column to transactions table
      await db.execute('ALTER TABLE transactions ADD COLUMN member TEXT DEFAULT "Me"');
    }
  }

  // User methods
  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await database;
    return await db.insert('users', user);
  }

  Future<Map<String, dynamic>?> getUser(int id) async {
    final db = await database;
    final result = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateUser(int id, Map<String, dynamic> user) async {
    final db = await database;
    return await db.update('users', user, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteUser(int id) async {
    final db = await database;
    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  // Transaction methods
  Future<int> insertTransaction(Map<String, dynamic> transaction) async {
    final db = await database;
    return await db.insert('transactions', transaction);
  }

  Future<List<Map<String, dynamic>>> getTransactions() async {
    final db = await database;
    return await db.query('transactions', orderBy: 'date DESC');
  }

  Future<int> updateTransaction(int id, Map<String, dynamic> transaction) async {
    final db = await database;
    return await db.update('transactions', transaction, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // Group expense methods
  Future<int> insertGroupExpense(Map<String, dynamic> expense) async {
    final db = await database;
    return await db.insert('group_expenses', expense);
  }

  Future<List<Map<String, dynamic>>> getGroupExpenses() async {
    final db = await database;
    return await db.query('group_expenses', orderBy: 'date DESC');
  }

  Future<int> updateGroupExpense(int id, Map<String, dynamic> expense) async {
    final db = await database;
    return await db.update('group_expenses', expense, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteGroupExpense(int id) async {
    final db = await database;
    return await db.delete('group_expenses', where: 'id = ?', whereArgs: [id]);
  }

  // Loan methods
  Future<int> insertLoan(Map<String, dynamic> loan) async {
    final db = await database;
    return await db.insert('loans', loan);
  }

  Future<List<Map<String, dynamic>>> getLoans() async {
    final db = await database;
    return await db.query('loans', orderBy: 'date DESC');
  }

  Future<int> updateLoan(int id, Map<String, dynamic> loan) async {
    final db = await database;
    return await db.update('loans', loan, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteLoan(int id) async {
    final db = await database;
    return await db.delete('loans', where: 'id = ?', whereArgs: [id]);
  }

  // Utility methods
  Future<double> getTotalMoney() async {
    final db = await database;
    final user = await getUser(1);
    final initialMoney = (user?['initialMoney'] as double?) ?? 0.0;
    final groupMembers = (user?['groupMembers'] as String?)?.split(',') ?? [];
    final includeGroupExpenses = groupMembers.contains('Me');

    final incomeResult = await db.rawQuery('SELECT SUM(amount) as total FROM transactions WHERE type = "income"');
    final income = (incomeResult.first['total'] as double?) ?? 0.0;

    double expense;
    if (includeGroupExpenses) {
      final result = await db.rawQuery('SELECT SUM(amount) as total FROM transactions WHERE type = "expense"');
      expense = (result.first['total'] as double?) ?? 0.0;
    } else {
      final result = await db.rawQuery('SELECT SUM(amount) as total FROM transactions WHERE type = "expense" AND description NOT LIKE "Group expense:%"');
      expense = (result.first['total'] as double?) ?? 0.0;
    }

    return initialMoney + income - expense;
  }

  Future<double> getTotalSpent() async {
    final db = await database;
    final user = await getUser(1);
    final groupMembers = (user?['groupMembers'] as String?)?.split(',') ?? [];
    final includeGroupExpenses = groupMembers.contains('Me');

    if (includeGroupExpenses) {
      final result = await db.rawQuery('SELECT SUM(amount) as total FROM transactions WHERE type = "expense"');
      return (result.first['total'] as double?) ?? 0.0;
    } else {
      final result = await db.rawQuery('SELECT SUM(amount) as total FROM transactions WHERE type = "expense" AND description NOT LIKE "Group expense:%"');
      return (result.first['total'] as double?) ?? 0.0;
    }
  }
}
