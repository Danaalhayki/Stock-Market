import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user_model.dart';
import '../models/portfolio_item_model.dart';
import '../models/transaction_model.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'stock_market.db');
    return openDatabase(path, version: 1, onCreate: _createDb);
  }

  Future<void> _createDb(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 1000000.0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE portfolio (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        symbol TEXT NOT NULL,
        stock_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        average_buy_price REAL NOT NULL,
        last_updated TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id),
        UNIQUE(user_id, symbol)
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        symbol TEXT NOT NULL,
        stock_name TEXT NOT NULL,
        type TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        price REAL NOT NULL,
        total_amount REAL NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
  }

  // ── Users ──────────────────────────────────────────────
  Future<int> insertUser(UserModel user) async {
    final db = await database;
    try {
      return await db.insert('users', user.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort);
    } on DatabaseException catch (e) {
      final msg = e.toString();
      if (msg.contains('UNIQUE constraint failed: users.email')) {
        throw Exception('Email already registered');
      }
      if (msg.contains('UNIQUE constraint failed: users.username')) {
        throw Exception('Username already taken');
      }
      rethrow;
    }
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final db = await database;
    final normalized = email.trim().toLowerCase();
    developer.log('getUserByEmail lookup for "$normalized"',
        name: 'DatabaseService');
    final rows = await db.query('users',
        where: 'email = ?', whereArgs: [normalized]);
    developer.log('getUserByEmail -> ${rows.length} row(s) found',
        name: 'DatabaseService');
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<UserModel?> getUserById(int id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  /// Debug helper: closes the open connection and deletes the database file
  /// so the next call to [database] recreates a fresh schema and empty tables.
  Future<void> resetDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'stock_market.db');
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    await deleteDatabase(path);
    developer.log('Database file deleted at $path', name: 'DatabaseService');
  }

  Future<void> updateBalance(int userId, double newBalance) async {
    final db = await database;
    await db.update('users', {'balance': newBalance},
        where: 'id = ?', whereArgs: [userId]);
  }

  // ── Portfolio ───────────────────────────────────────────
  Future<List<PortfolioItemModel>> getPortfolio(int userId) async {
    final db = await database;
    final rows = await db.query('portfolio',
        where: 'user_id = ? AND quantity > 0', whereArgs: [userId]);
    return rows.map(PortfolioItemModel.fromMap).toList();
  }

  Future<PortfolioItemModel?> getPortfolioItem(
      int userId, String symbol) async {
    final db = await database;
    final rows = await db.query('portfolio',
        where: 'user_id = ? AND symbol = ?', whereArgs: [userId, symbol]);
    if (rows.isEmpty) return null;
    return PortfolioItemModel.fromMap(rows.first);
  }

  Future<void> upsertPortfolioItem(PortfolioItemModel item) async {
    final db = await database;
    await db.insert('portfolio', item.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deletePortfolioItem(int userId, String symbol) async {
    final db = await database;
    await db.delete('portfolio',
        where: 'user_id = ? AND symbol = ?', whereArgs: [userId, symbol]);
  }

  // ── Transactions ────────────────────────────────────────
  Future<int> insertTransaction(TransactionModel tx) async {
    final db = await database;
    return db.insert('transactions', tx.toMap());
  }

  Future<List<TransactionModel>> getTransactions(int userId) async {
    final db = await database;
    final rows = await db.query('transactions',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'timestamp DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }
}
