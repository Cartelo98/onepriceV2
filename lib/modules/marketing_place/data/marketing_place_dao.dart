import 'dart:io';

import 'package:dio/dio.dart' as dio;
import 'package:get/get.dart';
//import 'package:get/get_core/src/get_main.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import '../../../core/network/odoo_rpc.dart';
import 'marketing_place_model.dart';

class DaoMarketingPlace {
  /// Accès DB (via ton AppDb)
  Future<Database> get _db async => AppDb.instance;

  // -------------------------
  // MAPPING
  // -------------------------
  MarketingPlace _fromMap(Map<String, dynamic> map) {
    return MarketingPlace.fromMap(map);
  }

  // -------------------------
  // GET MAX ID
  // -------------------------
  Future<int> getMaxId() async {
    final db = await _db;
    final res =
    await db.rawQuery('SELECT MAX(id) as maxId FROM MARKETINGPLACE');
    final v = res.first['maxId'];
    return v == null ? 0 : v as int;
  }

  // -------------------------
  // GET BY ID
  // -------------------------
  Future<MarketingPlace?> getMarketingPlaceById(int id) async {
    final db = await _db;
    final maps = await db.query(
      MarketingPlace.tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return _fromMap(maps.first);
    }
    return null;
  }

  // -------------------------
  // GET BY TOKEN (clé métier)
  // -------------------------
  Future<MarketingPlace?> getMarketingPlaceByToken(String token) async {
    final db = await _db;
    final maps = await db.query(
      MarketingPlace.tableName,
      where: 'place_token = ?',
      whereArgs: [token],
    );
    if (maps.isNotEmpty) {
      return _fromMap(maps.first);
    }
    return null;
  }

  Future<MarketingPlace?> getById(int id) async {
    final db = await AppDb.instance;

    final res = await db.query(
      'MARKETINGPLACE',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (res.isEmpty) return null;
    return MarketingPlace.fromMap(res.first);
  }


  // -------------------------
  // INSERT
  // -------------------------
  Future<MarketingPlace> insertMarketingPlace(MarketingPlace place) async {
    final db = await _db;
    final id = await db.insert(
      MarketingPlace.tableName,
      place.toMap(),
    );
    return (await getMarketingPlaceById(id))!;
  }


  // -------------------------
  // UPDATE
  // -------------------------
  Future<MarketingPlace> updateMarketingPlace(MarketingPlace place) async {
    final db = await _db;
    await db.update(
      MarketingPlace.tableName,
      place.toMap(),
      where: 'id = ?',
      whereArgs: [place.id],
    );
    return (await getMarketingPlaceById(place.id!))!;
  }

  Future<List<MarketingPlace>> getAll() async {
    final db = await AppDb.instance;
    final res = await db.query('MARKETINGPLACE');
    return res.map(MarketingPlace.fromMap).toList();
  }


  // -------------------------
  // GET ALL
  // -------------------------
  Future<List<MarketingPlace>> getAllMarketingPlace() async {
    final db = await _db;
    final maps = await db.query(
      MarketingPlace.tableName,
      orderBy: 'id DESC',
    );
    return maps.map(_fromMap).toList();
  }

  // -------------------------
  // GET ALL WITH CONDITION
  // -------------------------
  Future<List<MarketingPlace>> getAllMarketingPlaceCondition(
      String where, [
        List<dynamic>? whereArgs,
      ]) async {
    final db = await _db;
    final maps = await db.query(
      MarketingPlace.tableName,
      where: where,
      whereArgs: whereArgs,
      orderBy: 'id DESC',
    );
    return maps.map(_fromMap).toList();
  }

  Future<T> _withRetryHttpClose<T>(
      Future<T> Function(OdooRpc rpc) run,
      ) async {
    int attempts = 0;

    if (!Get.isRegistered<OdooRpc>()) {
      throw Exception('Session Odoo inexistante. Veuillez vous reconnecter.');
    }

    final rpc = Get.find<OdooRpc>();

    if (!rpc.isAuthenticated) {
      throw Exception('Session Odoo expirée. Veuillez vous reconnecter.');
    }

    while (true) {
      try {
        return await run(rpc);
      } on dio.DioException catch (e) {
        attempts++;

        final msg = e.error?.toString() ?? e.message ?? '';
        final isSocketClosed =
            msg.contains('Connection closed') || e.error is HttpException;

        if (attempts <= 3 && isSocketClosed) {
          await Future.delayed(const Duration(milliseconds: 300));
          continue;
        }
        rethrow;
      }
    }
  }



  /// --------------------------------------------------
  /// SYNC ODOO → SQLITE
  /// --------------------------------------------------
  Future<int> syncFromOdooJsonRpc({int pageSize = 200}) async {
    final db = await _db;

    int touched = 0;
    int offset = 0;

    final fields = ['id', 'name', 'place_token'];

    while (true) {
      final rows = await _withRetryHttpClose<List<Map<String, dynamic>>>(
            (rpc) async {
          final result = await rpc.callKw(
            model: 'marketingplace.template', // ⚠️ nom réel Odoo
            method: 'search_read',
            args: const [],
            kwargs: {
              'domain': [],
              'fields': fields,
              'limit': pageSize,
              'offset': offset,
              'order': 'id asc',
            },
          );

          return (result as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        },
      );

      if (rows.isEmpty) break;

      await db.transaction((txn) async {
        for (final r in rows) {
          await txn.insert(
            MarketingPlace.tableName,
            {
              'id': r['id'],
              'name': r['name'],
              'place_token': r['place_token'],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          touched++;
        }
      });

      offset += rows.length;
      if (rows.length < pageSize) break;
    }

    return touched;
  }

}
