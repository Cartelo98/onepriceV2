import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'stock_consumed_model.dart';

class StockConsumedDao {
  Future<Database> get _db async => AppDb.instance;

  Future<void> ensureSchema() async {
    final db = await _db;
    await db.execute(StockConsumed.createTable);

    // équivalent upgrade(activity)
    final cols = await db.rawQuery(
      "PRAGMA table_info(${StockConsumed.table})",
    );

    final hasActivity =
    cols.any((c) => c['name'] == 'activity');

    if (!hasActivity) {
      await db.execute(
        'ALTER TABLE ${StockConsumed.table} ADD activity INTEGER DEFAULT NULL',
      );
    }
  }

  // ---------- CRUD ----------

  Future<StockConsumed?> getById(int id) async {
    await ensureSchema();
    final db = await _db;

    final rows = await db.query(
      StockConsumed.table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return StockConsumed.fromDb(rows.first);
  }

  Future<StockConsumed?> getByToken(String token) async {
    await ensureSchema();
    final db = await _db;

    final rows = await db.query(
      StockConsumed.table,
      where: 'stock_token = ?',
      whereArgs: [token],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return StockConsumed.fromDb(rows.first);
  }

  Future<StockConsumed> insert(StockConsumed stock) async {
    await ensureSchema();
    final db = await _db;

    final id = await db.insert(
      StockConsumed.table,
      stock.toDb()..remove('id'),
    );

    return (await getById(id))!;
  }

  Future<StockConsumed> update(StockConsumed stock) async {
    await ensureSchema();
    final db = await _db;

    await db.update(
      StockConsumed.table,
      stock.toDb()..remove('id'),
      where: 'id = ?',
      whereArgs: [stock.id],
    );

    return (await getById(stock.id!))!;
  }

  Future<void> delete(StockConsumed stock) async {
    final db = await _db;
    await db.delete(
      StockConsumed.table,
      where: 'id = ?',
      whereArgs: [stock.id],
    );
  }

  Future<List<StockConsumed>> getAll() async {
    await ensureSchema();
    final db = await _db;

    final rows = await db.query(
      StockConsumed.table,
      orderBy: 'id DESC',
    );

    return rows.map(StockConsumed.fromDb).toList();
  }

  Future<List<StockConsumed>> getAllWhere(String where) async {
    await ensureSchema();
    final db = await _db;

    final rows = await db.query(
      StockConsumed.table,
      where: where,
      orderBy: 'id DESC',
    );

    return rows.map(StockConsumed.fromDb).toList();
  }
}
