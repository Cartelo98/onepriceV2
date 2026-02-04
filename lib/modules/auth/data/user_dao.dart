import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'user_model.dart';

class UserDao {
  static const String table = 'RESUSER';
  Future<Database> get _db async => AppDb.instance;

  Future<void> ensureSchema() async {
    final db = await _db;
    await db.execute('''
  CREATE TABLE IF NOT EXISTS $table (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT,
    login TEXT,
    email TEXT,
    password TEXT,
    date_last_connect TEXT,
    company INTEGER,
    is_connect INTEGER DEFAULT 0,
    odoo_id INTEGER
  )
''');

  }

  // ─────────────────────────────────────────────
  // UPSERT (OBLIGATOIRE POUR LOGIN)
  // ─────────────────────────────────────────────
  Future<void> upsert(User u) async {
    final db = await _db;
    await ensureSchema();

    await db.transaction((txn) async {
      final existing = await txn.query(
        table,
        where: 'odoo_id = ?',
        whereArgs: [u.id],
        limit: 1,
      );

      final row = u.toRow();

      if (existing.isEmpty) {
        await txn.insert(table, row);
      } else {
        await txn.update(
          table,
          row,
          where: 'odoo_id = ?',
          whereArgs: [u.id],
        );
      }
    });
  }

  // =========================
  // 🔑 CURRENT USER
  // =========================
  Future<User?> getCurrentUser() async {
    final db = await _db;
    await ensureSchema();

    final res = await db.query(
      table,
      where: 'is_connect = 1',
      orderBy: 'date_last_connect DESC',
      limit: 1,
    );

    if (res.isEmpty) return null;
    return User.fromRow(res.first);
  }


  // =========================
  // 📋 ALL USERS
  // =========================
  Future<List<User>> getAllUsers() async {
    final db = await _db;
    await ensureSchema();

    final rows = await db.query(table);
    return rows.map((e) => User.fromRow(e)).toList();
  }

  // =========================
  // 🔍 BY LOCAL ID
  // =========================
  Future<User?> byId(int id) async {
    final db = await _db;
    await ensureSchema();

    final rows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    return rows.isEmpty ? null : User.fromRow(rows.first);
  }

  // =========================
  // 🔐 LOGIN / LOGOUT
  // =========================
  Future<void> setStatus(
      int odooId, {
        required bool connected,
        String? dateIso,
      }) async {
    final db = await _db;
    await ensureSchema();

    await db.update(
      table,
      {
        'is_connect': connected ? 1 : 0,
        if (dateIso != null) 'date_last_connect': dateIso,
      },
      where: 'odoo_id = ?',
      whereArgs: [odooId],
    );
  }
}

