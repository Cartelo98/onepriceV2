import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_db.dart';
import 'paiement_model.dart';

class PaiementDao {
  Future<Database> get _db async => await AppDb.instance;

  Future<void> ensureSchema() async {
    final db = await _db;
    await db.execute(PaiementTable.createTable);
    await PaiementTable.ensureNewColumns(db);
  }

  Future<double> sumPaidBySale(int saleOrderId) async {
    final db = await _db;

    final res = await db.rawQuery('''
    SELECT COALESCE(SUM(amount_total), 0) AS total
    FROM PAIEMENT
    WHERE saleorder = ?
      AND is_synchronized = 1
  ''', [saleOrderId]);

    if (res.isEmpty) return 0.0;

    final v = res.first['total'];
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  Future<double> sumAllPaid() async {
    final db = await _db;
    final res = await db.rawQuery(
      'SELECT SUM(amount_total) as total FROM PAIEMENT WHERE is_synchronized = 1',
    );
    final v = res.first['total'];
    if (v == null) return 0.0;
    return (v as num).toDouble();
  }



  Future<int> getMaxId() async {
    final db = await _db;
    final res = await db.rawQuery(
      'SELECT MAX(${PaiementTable.id}) AS max_id FROM ${PaiementTable.table}',
    );
    final v = Sqflite.firstIntValue(res);
    return v ?? 0;
  }

  Future<Paiement> insert(Paiement p) async {
    await ensureSchema();
    final db = await _db;
    final id = await db.insert(
      PaiementTable.table,
      p.toMap()..remove(PaiementTable.id),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    p.id = id;
    return p;
  }

  Future<int> update(Paiement p) async {
    if (p.id == null) {
      throw ArgumentError('update() nécessite un id non nul');
    }
    await ensureSchema();
    final db = await _db;

    print('[PAIEMENT DAO] update() pour id=${p.id}, data=${p.toMap()}');

    final rows = await db.update(
      PaiementTable.table,
      p.toMap(),
      where: '${PaiementTable.id} = ?',
      whereArgs: [p.id],
    );

    print('[PAIEMENT DAO] rows modifiées=$rows');

    return rows;
  }

  Future<Paiement?> getById(int id) async {
    await ensureSchema();
    final db = await _db;
    final rows = await db.query(
      PaiementTable.table,
      columns: PaiementTable.columns,
      where: '${PaiementTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    print('[PAIEMENT DAO] getById($id) -> ${rows.isEmpty ? 'aucun' : rows.first}');
    if (rows.isEmpty) return null;
    return Paiement.fromJsonDB(rows.first);
  }

  Future<List<Paiement>> getSynced() async {
    await ensureSchema();
    final db = await _db;
    final rows = await db.query(
      PaiementTable.table,
      columns: PaiementTable.columns,
      where: '${PaiementTable.isSynchronized} = ?',
      whereArgs: [1],
      orderBy: '${PaiementTable.id} DESC',
    );
    return rows.map((m) => Paiement.fromJsonDB(m)).toList();
  }



  Future<int> deleteById(int id) async {
    final db = await _db;
    return db.delete(
      PaiementTable.table,
      where: '${PaiementTable.id} = ?',
      whereArgs: [id],
    );
  }

  Future<List<Paiement>> getAll() async {
    await ensureSchema();
    final db = await _db;
    final rows = await db.query(
      PaiementTable.table,
      columns: PaiementTable.columns,
      orderBy: '${PaiementTable.id} DESC',
    );
    return rows.map((m) => Paiement.fromJsonDB(m)).toList();
  }

  Future<List<Paiement>> getNotSynced() async {
    await ensureSchema();
    final db = await _db;
    final rows = await db.query(
      PaiementTable.table,
      columns: PaiementTable.columns,
      where: '${PaiementTable.isSynchronized} = ?',
      whereArgs: [0],
    );
    return rows.map((m) => Paiement.fromJsonDB(m)).toList();
  }

  // Future<Paiement?> getById(int id) async {
  //   await ensureSchema();
  //   final db = await _db;
  //   final rows = await db.query(
  //     PaiementTable.table,
  //     columns: PaiementTable.columns,
  //     where: '${PaiementTable.id} = ?',
  //     whereArgs: [id],
  //     limit: 1,
  //   );
  //   if (rows.isEmpty) return null;
  //   return Paiement.fromJsonDB(rows.first);
  // }
}
