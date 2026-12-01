import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._init();
  static Database? _database;

  AppDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('almuhasib_alsagheer.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        currency TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        kind TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        note TEXT,
        transaction_date INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // بيانات افتراضية أولية
    final now = DateTime.now().millisecondsSinceEpoch;
    const uuid = Uuid();
    await db.insert('accounts', {
      'id': uuid.v4(),
      'name': 'الصندوق الرئيسي',
      'type': 'صندوق',
      'currency': 'ر.ي',
      'updated_at': now,
      'is_synced': 0,
      'is_deleted': 0,
    });

    final defaultCategories = [
      {'title': 'مبيعات', 'kind': 'IN'},
      {'title': 'راتب / دخل', 'kind': 'IN'},
      {'title': 'مشتريات', 'kind': 'OUT'},
      {'title': 'مصروفات تشغيلية', 'kind': 'OUT'},
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', {
        'id': uuid.v4(),
        'title': cat['title'],
        'kind': cat['kind'],
        'updated_at': now,
        'is_synced': 0,
        'is_deleted': 0,
      });
    }
  }

  // --- الحسابات ---
  Future<List<AccountModel>> getAccounts() async {
    final db = await instance.database;
    final maps = await db.query('accounts', where: 'is_deleted = 0', orderBy: 'updated_at DESC');
    return maps.map((e) => AccountModel.fromMap(e)).toList();
  }

  Future<void> upsertAccount(AccountModel account) async {
    final db = await instance.database;
    await db.insert('accounts', account.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteAccount(String id) async {
    final db = await instance.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update('accounts', {'is_deleted': 1, 'is_synced': 0, 'updated_at': now}, where: 'id = ?', whereArgs: [id]);
  }

  // --- التصنيفات ---
  Future<List<CategoryModel>> getCategories() async {
    final db = await instance.database;
    final maps = await db.query('categories', where: 'is_deleted = 0', orderBy: 'title ASC');
    return maps.map((e) => CategoryModel.fromMap(e)).toList();
  }

  Future<void> upsertCategory(CategoryModel cat) async {
    final db = await instance.database;
    await db.insert('categories', cat.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --- العمليات ---
  Future<List<TransactionModel>> getTransactions({String? accountId}) async {
    final db = await instance.database;
    final maps = await db.query(
      'transactions',
      where: accountId != null ? 'is_deleted = 0 AND account_id = ?' : 'is_deleted = 0',
      whereArgs: accountId != null ? [accountId] : null,
      orderBy: 'transaction_date DESC',
    );
    return maps.map((e) => TransactionModel.fromMap(e)).toList();
  }

  Future<void> upsertTransaction(TransactionModel tx) async {
    final db = await instance.database;
    await db.insert('transactions', tx.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTransaction(String id) async {
    final db = await instance.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update('transactions', {'is_deleted': 1, 'is_synced': 0, 'updated_at': now}, where: 'id = ?', whereArgs: [id]);
  }
}
