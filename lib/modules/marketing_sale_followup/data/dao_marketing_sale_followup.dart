import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'marketing_sale_followup_model.dart';

class DaoMarketingSaleFollowup {
  static const table = 'MARKETINGSALEFOLLOWUP';

  Future<Database> get _db async => AppDb.instance;

  // ─────────────────────────────────────────────
  // CREATE TABLE (équivalent Android)
  // ─────────────────────────────────────────────
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        date TEXT,
        heure TEXT,
        qty REAL,
        pu REAL,
        amount_total REAL,
        product INTEGER,
        company INTEGER,
        user INTEGER,
        place INTEGER,
        marketingsale_token TEXT,
        state TEXT,
        state_on_server TEXT,
        latitude TEXT,
        longitude TEXT,
        is_synchronized INTEGER
      )
    ''');
  }

  // ─────────────────────────────────────────────
  // INSERT
  // ─────────────────────────────────────────────
  Future<MarketingSaleFollowup> insert(MarketingSaleFollowup sale) async {
    final db = await _db;
    final id = await db.insert(table, sale.toMap());
    return getById(id);
  }

  // ─────────────────────────────────────────────
// DISTINCT PRODUCT IDS
// équivalent Android : SELECT DISTINCT product
// ─────────────────────────────────────────────
  Future<List<int>> getDistinctProductIds() async {
    final db = await _db;

    final res = await db.rawQuery('''
    SELECT DISTINCT product 
    FROM $table
    WHERE product IS NOT NULL
  ''');

    return res
        .map((row) => row['product'])
        .whereType<int>()
        .toList();
  }


  Future<List<MarketingSaleFollowup>> getAllOrdered() async {
    final db = await _db;
    final rows = await db.query(
      table,
      orderBy: 'id DESC',
    );

    return rows.map((e) => MarketingSaleFollowup.fromRow(e)).toList();
  }


  // ─────────────────────────────────────────────
  // UPDATE
  // ─────────────────────────────────────────────
  Future<MarketingSaleFollowup> update(MarketingSaleFollowup sale) async {
    final db = await _db;
    await db.update(
      table,
      sale.toMap(),
      where: 'id = ?',
      whereArgs: [sale.id],
    );
    return getById(sale.id!);
  }

  // ─────────────────────────────────────────────
  // ✅ GET BY USER (NOUVEAU – CORRECTION)
  // ─────────────────────────────────────────────
  Future<List<MarketingSaleFollowup>> getByUser(int userId) async {
    final db = await _db;
    final res = await db.query(
      table,
      where: 'user = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );

    return res.map(MarketingSaleFollowup.fromMap).toList();
  }

  // ─────────────────────────────────────────────
  // GET BY ID
  // ─────────────────────────────────────────────
  Future<MarketingSaleFollowup> getById(int id) async {
    final db = await _db;
    final res = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
    );
    return MarketingSaleFollowup.fromMap(res.first);
  }

  // ─────────────────────────────────────────────
  // GET ALL
  // ─────────────────────────────────────────────
  Future<List<MarketingSaleFollowup>> getAll() async {
    final db = await _db;
    final res = await db.query(table, orderBy: 'id DESC');
    return res.map(MarketingSaleFollowup.fromMap).toList();
  }

  // ─────────────────────────────────────────────
  // DELETE
  // ─────────────────────────────────────────────
  Future<void> delete(MarketingSaleFollowup sale) async {
    final db = await _db;
    await db.delete(
      table,
      where: 'id = ?',
      whereArgs: [sale.id],
    );
  }

  // ─────────────────────────────────────────────
  // MAX ID (équivalent getmaxid)
  // ─────────────────────────────────────────────
  Future<int> getMaxId() async {
    final db = await _db;
    final res = await db.rawQuery('SELECT MAX(id) as maxId FROM $table');
    return res.first['maxId'] as int? ?? 0;
  }
}
