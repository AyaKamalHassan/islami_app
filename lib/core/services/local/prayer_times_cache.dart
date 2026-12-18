import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local store for the prayer times, kept in SQLite.
///
/// One row per (day, city, country, method), so today's answer is reused all
/// day and yesterday's row is still there as a fallback when the phone is
/// offline.
abstract class PrayerTimesCache {
  Future<Map<String, dynamic>?> read({
    required String day,
    required String city,
    required String country,
    required int method,
  });

  /// Newest saved row for this city, whatever its day. Used when offline.
  Future<Map<String, dynamic>?> readLatest({
    required String city,
    required String country,
    required int method,
  });

  Future<void> save({
    required String day,
    required String city,
    required String country,
    required int method,
    required Map<String, dynamic> payload,
  });

  Future<void> close();
}

class SqlitePrayerTimesCache implements PrayerTimesCache {
  static const String _databaseName = 'islami_cache.db';
  static const String _tableName = 'prayer_times';

  Database? _database;

  Future<Database> _open() async {
    final existing = _database;
    if (existing != null) return existing;

    final path = p.join(await getDatabasesPath(), _databaseName);
    final database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            day TEXT NOT NULL,
            city TEXT NOT NULL,
            country TEXT NOT NULL,
            method INTEGER NOT NULL,
            payload TEXT NOT NULL,
            cached_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE UNIQUE INDEX idx_prayer_times_lookup '
          'ON $_tableName (day, city, country, method)',
        );
      },
    );
    _database = database;
    return database;
  }

  @override
  Future<Map<String, dynamic>?> read({
    required String day,
    required String city,
    required String country,
    required int method,
  }) async {
    final db = await _open();
    final rows = await db.query(
      _tableName,
      columns: const ['payload'],
      where: 'day = ? AND city = ? AND country = ? AND method = ?',
      whereArgs: [day, city, country, method],
      limit: 1,
    );
    return _decode(rows);
  }

  @override
  Future<Map<String, dynamic>?> readLatest({
    required String city,
    required String country,
    required int method,
  }) async {
    final db = await _open();
    final rows = await db.query(
      _tableName,
      columns: const ['payload'],
      where: 'city = ? AND country = ? AND method = ?',
      whereArgs: [city, country, method],
      orderBy: 'cached_at DESC',
      limit: 1,
    );
    return _decode(rows);
  }

  @override
  Future<void> save({
    required String day,
    required String city,
    required String country,
    required int method,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _open();
    await db.insert(
      _tableName,
      {
        'day': day,
        'city': city,
        'country': country,
        'method': method,
        'payload': jsonEncode(payload),
        'cached_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }

  Map<String, dynamic>? _decode(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return null;
    final raw = rows.first['payload'];
    if (raw is! String || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}
