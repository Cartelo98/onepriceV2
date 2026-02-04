// lib/modules/purchase/data/purchase_dao.dart
import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_db.dart';
import 'purchase_model.dart';

class PurchaseDao {
  static const tableName = 'PURCHASE';

  Future<Database> get _db async => AppDb.instance;

  Future<PurchaseModel?> getById(int id) async {
    final db = await _db;
    final rows = await db.query(
      tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PurchaseModel.fromMap(rows.first);
  }

  Future<List<PurchaseModel>> getAll() async {
    final db = await _db;
    final rows = await db.query(tableName, orderBy: 'id DESC');
    return rows.map((m) => PurchaseModel.fromMap(m)).toList();
  }

  Future<List<PurchaseModel>> getAllWhere(String where, List<Object?> args) async {
    final db = await _db;
    final rows = await db.query(
      tableName,
      where: where,
      whereArgs: args,
      orderBy: 'id DESC',
    );
    return rows.map((m) => PurchaseModel.fromMap(m)).toList();
  }
}
