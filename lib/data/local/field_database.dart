import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/customer.dart';
import '../../models/pending_reading.dart';

class FieldDatabase {
  FieldDatabase._();
  static final FieldDatabase instance = FieldDatabase._();

  static const _dbName = 'meter-field-db';
  static const _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, _dbName),
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE customers_cache (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            phone TEXT,
            initial_reading REAL NOT NULL,
            last_reading REAL NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE pending_readings (
            client_uuid TEXT PRIMARY KEY,
            customer_id INTEGER NOT NULL,
            reading_date TEXT NOT NULL,
            reading_value REAL NOT NULL,
            note TEXT,
            owner_user_id INTEGER NOT NULL,
            saved_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_log (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            line TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> replaceCustomers(List<Customer> customers) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('customers_cache');
      for (final customer in customers) {
        await txn.insert('customers_cache', customer.toDbMap());
      }
    });
  }

  Future<List<Customer>> getAllCustomers() async {
    final db = await database;
    final rows = await db.query('customers_cache', orderBy: 'id ASC');
    return rows.map(Customer.fromDbMap).toList();
  }

  Future<void> upsertPendingReading(PendingReading reading) async {
    final db = await database;
    await db.insert(
      'pending_readings',
      reading.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deletePendingReading(String clientUuid) async {
    final db = await database;
    await db.delete(
      'pending_readings',
      where: 'client_uuid = ?',
      whereArgs: [clientUuid],
    );
  }

  Future<List<PendingReading>> getAllPendingReadings() async {
    final db = await database;
    final rows = await db.query('pending_readings');
    return rows.map(PendingReading.fromDbMap).toList();
  }

  Future<List<PendingReading>> getPendingForUser(int userId) async {
    final all = await getAllPendingReadings();
    return all
        .where((item) => item.ownerUserId == userId)
        .toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
  }

  Future<PendingReading?> findPendingForCustomer(int userId, int customerId) async {
    final pending = await getPendingForUser(userId);
    for (final item in pending) {
      if (item.customerId == customerId) return item;
    }
    return null;
  }

  Future<void> appendLog(String line) async {
    final db = await database;
    await db.insert('sync_log', {'line': line});
    final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM sync_log'),
        ) ??
        0;
    if (count > 100) {
      await db.rawDelete('''
        DELETE FROM sync_log WHERE id NOT IN (
          SELECT id FROM sync_log ORDER BY id DESC LIMIT 100
        )
      ''');
    }
  }

  Future<List<String>> getRecentLogs({int limit = 40}) async {
    final db = await database;
    final rows = await db.query(
      'sync_log',
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.map((r) => r['line'] as String).toList().reversed.toList();
  }
}
