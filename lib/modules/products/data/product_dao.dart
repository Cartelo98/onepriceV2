// lib/modules/products/data/product_dao.dart
import 'dart:convert';
import 'dart:developer';
import 'dart:io';


import 'package:dio/dio.dart' as dio;

import '../../../core/network/odoo_rpc.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';


import 'package:sqflite/sqflite.dart';

import '../../../core/config/app_config.dart';
import '../../../core/db/app_db.dart';
import 'product_model.dart';

class ProductDao {
  Future<void> ensureSchema() async {
    final db = await AppDb.instance;

    // 1) Table minimale stricte (schéma de base)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS PRODUCT(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        company INTEGER,
        product_name TEXT,
        product_code TEXT,
        product_price_unit REAL,
        product_qty REAL,
        product_cost REAL,
        product_token TEXT
      );
    ''');

    // 2) S'assurer que les colonnes existent (migration safe)
    await _addColumnIfMissing(db, 'PRODUCT', 'company', 'INTEGER');
    await _addColumnIfMissing(db, 'PRODUCT', 'product_name', 'TEXT');
    await _addColumnIfMissing(db, 'PRODUCT', 'product_code', 'TEXT');
    await _addColumnIfMissing(db, 'PRODUCT', 'product_price_unit', 'REAL');
    await _addColumnIfMissing(db, 'PRODUCT', 'product_qty', 'REAL');
    await _addColumnIfMissing(db, 'PRODUCT', 'product_cost', 'REAL');
    await _addColumnIfMissing(db, 'PRODUCT', 'product_token', 'TEXT');

    // 3) Index (2 UNIQUES pour ON CONFLICT)
    await _createUniqueIndexIfMissing(
      db,
      name: 'ux_product_token',
      table: 'PRODUCT',
      column: 'product_token',
    );
    await _createUniqueIndexIfMissing(
      db,
      name: 'ux_product_code',
      table: 'PRODUCT',
      column: 'product_code',
    );

    // Index non-uniques utiles
    await _createIndexIfMissing(
      db,
      name: 'idx_product_name',
      table: 'PRODUCT',
      column: 'product_name',
    );
  }

  // ───────────────── Helpers schema ─────────────────
  Future<void> _addColumnIfMissing(
      Database db,
      String table,
      String column,
      String type,
      ) async {
    final cols = await db.rawQuery('PRAGMA table_info($table);');
    final exists = cols.any((c) => (c['name'] as String?) == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $type;');
    }
  }

  Future<double?> getPriceForZone({
    required int productId,
    required String zone,
  }) async {
    final db = await AppDb.instance;

    final res = await db.rawQuery(
      '''
    SELECT price
    FROM product_price_zone
    WHERE product_id = ?
      AND zone = ?
      AND active = 1
    LIMIT 1
    ''',
      [productId, zone],
    );

    if (res.isEmpty) return null;
    return (res.first['price'] as num).toDouble();
  }


  Future<void> _createIndexIfMissing(
      Database db, {
        required String name,
        required String table,
        required String column,
      }) async {
    final cols = await db.rawQuery('PRAGMA table_info($table);');
    final hasColumn = cols.any((c) => (c['name'] as String?) == column);
    if (!hasColumn) return;

    final idx = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='index' AND name=?;",
      [name],
    );
    if (idx.isEmpty) {
      await db.execute('CREATE INDEX IF NOT EXISTS $name ON $table($column);');
    }
  }

  Future<void> _createUniqueIndexIfMissing(
      Database db, {
        required String name,
        required String table,
        required String column,
      }) async {
    final cols = await db.rawQuery('PRAGMA table_info($table);');
    final hasColumn = cols.any((c) => (c['name'] as String?) == column);
    if (!hasColumn) return;

    final idx = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='index' AND name=?;",
      [name],
    );
    if (idx.isEmpty) {
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS $name ON $table($column);',
      );
    }
  }

  // ───────────── CRUD ─────────────
  Future<int> insert(Product p) async {
    final db = await AppDb.instance;
    final map = p.toDb()..remove('id');
    return db.insert('PRODUCT', map);
  }

  Future<int> update(Product p) async {
    if (p.id == null) return 0;
    final db = await AppDb.instance;
    return db.update('PRODUCT', p.toDb(), where: 'id = ?', whereArgs: [p.id]);
  }

  Future<int> deleteById(int id) async {
    final db = await AppDb.instance;
    return db.delete('PRODUCT', where: 'id = ?', whereArgs: [id]);
  }

  Future<Product?> getById(int id) async {
    final db = await AppDb.instance;
    final rows =
    await db.query('PRODUCT', where: 'id=?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }



  Future<Product?> getByToken(String token) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      'PRODUCT',
      where: 'product_token=?',
      whereArgs: [token],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<int> count() async {
    final db = await AppDb.instance;
    final res = await db.rawQuery('SELECT COUNT(*) AS c FROM PRODUCT');
    if (res.isNotEmpty) {
      final v = res.first['c'];
      if (v is int) return v;
      return int.tryParse('$v') ?? 0;
    }
    return 0;
  }

  Future<List<Product>> page({
    String? q,
    required int limit,
    required int offset,
  }) async {
    final db = await AppDb.instance;
    final where = <String>[];
    final args = <Object?>[];

    if (q != null && q.trim().isNotEmpty) {
      where.add('(product_name LIKE ? OR product_code LIKE ?)');
      final like = '%${q.trim()}%';
      args
        ..add(like)
        ..add(like);
    }

    final rows = await db.query(
      'PRODUCT',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'product_name ASC, id DESC',
      limit: limit,
      offset: offset,
    );

    return rows.map((e) => Product.fromMap(e)).toList();
  }

  // ───────────── Upsert de masse (atomique, fiable) ─────────────
  Future<int> upsertMany(List<Product> list) async {
    if (list.isEmpty) return 0;
    final db = await AppDb.instance;

    int total = 0;

    await db.transaction((txn) async {
      for (final p in list) {
        final data = p.toDb();
        final token = (p.productToken ?? '').trim();
        final code = (p.productCode).trim();

        if (token.isNotEmpty) {
          final args = [
            data['company'],
            data['product_name'],
            data['product_code'],
            data['product_price_unit'],
            data['product_qty'],
            data['product_cost'],
            data['product_token'],
          ];

          await txn.rawInsert('''
            INSERT INTO PRODUCT(
              company, product_name, product_code,
              product_price_unit, product_qty, product_cost,
              product_token
            )
            VALUES(?,?,?,?,?,?,?)
            ON CONFLICT(product_token) DO UPDATE SET
              company            = excluded.company,
              product_name       = excluded.product_name,
              product_code       = excluded.product_code,
              product_price_unit = excluded.product_price_unit,
              product_qty        = excluded.product_qty,
              product_cost       = excluded.product_cost;
          ''', args);

          total++;
          continue;
        }

        if (code.isNotEmpty) {
          final args = [
            data['company'],
            data['product_name'],
            data['product_code'],
            data['product_price_unit'],
            data['product_qty'],
            data['product_cost'],
            data['product_token'],
          ];

          await txn.rawInsert('''
            INSERT INTO PRODUCT(
              company, product_name, product_code,
              product_price_unit, product_qty, product_cost,
              product_token
            )
            VALUES(?,?,?,?,?,?,?)
            ON CONFLICT(product_code) DO UPDATE SET
              company            = excluded.company,
              product_name       = excluded.product_name,
              product_price_unit = excluded.product_price_unit,
              product_qty        = excluded.product_qty,
              product_cost       = excluded.product_cost,
              product_token      = excluded.product_token;
          ''', args);

          total++;
          continue;
        }

        // Aucun token ni code → insert simple
        await txn.insert('PRODUCT', data);
        total++;
      }
    });

    return total;
  }

  // ───────────── Utilitaires audit ─────────────
  Future<Map<String, dynamic>?> findRawById(int id) async {
    final db = await AppDb.instance;
    final rows =
    await db.query('PRODUCT', where: 'id=?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first.map((k, v) => MapEntry(k, v));
  }

  String encodeRow(Map<String, dynamic> row) => jsonEncode(row);

  // ─────────────────────────────
  //       >>> ODOO FETCH <<<
  // ─────────────────────────────


  /// Récupère les **Articles vendables** depuis `product.template`
  /// (UI Odoo: filtre "Peut être vendu"), avec pagination.
  Future<List<Product>> fetchSellableTemplatesFromOdoo({
    int limit = 200,
    int offset = 0,
  }) async {
    final odoo = Get.find<OdooRpc>();

    final domain = [
      ['active', '=', true],
      ['sale_ok', '=', true],
      ['type', 'in', ['product', 'consu']],
    ];

    final result = await odoo.callKw(
      model: 'product.template',
      method: 'search_read',
      args: [domain],
      kwargs: {
        'fields': [
          'id',
          'name',
          'default_code',
          'list_price',
          'standard_price',
          'qty_available',
        ],
        'limit': limit,
        'offset': offset,
        'order': 'name asc',
      },
    );

    if (result is! List) return [];

    final list = <Product>[];

    for (final e in result) {
      if (e is! Map) continue;

      final price = e['list_price'];
      final cost  = e['standard_price'];
      final qty   = e['qty_available'];

      list.add(Product(
        company: AppConfig.companyIdInt,
        productName: (e['name'] ?? '').toString(),
        productCode: (e['default_code'] ?? '').toString(),
        productPriceUnit: (price is num) ? price : double.tryParse('$price'),
        productCost: (cost is num) ? cost : double.tryParse('$cost'),
        productQty: (qty is num) ? qty : double.tryParse('$qty'),
        productToken: 'tmpl:${e['id']}',
      ));
    }

    return list;
  }



  Future<List<Product>> getAll() async {
    final db = await AppDb.instance;
    final res = await db.query('PRODUCT');
    return res.map(Product.fromMap).toList();
  }

  Future<int> refreshProductsFromOdoo({
    int pageSize = 200,
    int maxPages = 50,
  }) async {
    await ensureSchema();

    int touched = 0;

    for (int page = 0; page < maxPages; page++) {
      final offset = page * pageSize;

      final chunk = await fetchSellableTemplatesFromOdoo(
        limit: pageSize,
        offset: offset,
      );

      if (chunk.isEmpty) break;

      final n = await upsertMany(chunk);
      touched += n;

      if (chunk.length < pageSize) break;
    }

    return touched;
  }



  /// Synchronise (pagination) uniquement les templates vendables vers la base locale
  Future<int> syncSellableTemplatesFromOdooToLocal({
    int pageSize = 200,
    int maxPages = 200,
  }) async {
    await ensureSchema();

    final box = GetStorage();
    final syncKey = 'sync_products_done_v1';

    // ⛔ Déjà synchronisé → on ne recommence pas
    if (box.read(syncKey) == true) {
      log('[SYNC PRODUCTS] déjà synchronisés → skip');
      return 0;
    }

    int touched = 0;

    for (int page = 0; page < maxPages; page++) {
      final offset = page * pageSize;

      try {
        final chunk = await fetchSellableTemplatesFromOdoo(
          limit: pageSize,
          offset: offset,
        );

        if (chunk.isEmpty) {
          log('[SYNC PRODUCTS] page=$page vide → arrêt');
          break;
        }

        final n = await upsertMany(chunk);
        touched += n;

        log('[SYNC PRODUCTS] page=$page → $n produits');

        // Fin naturelle
        if (chunk.length < pageSize) break;

        // 💤 Pause légère (anti saturation Odoo)
        await Future.delayed(const Duration(milliseconds: 250));
      } catch (e, st) {
        log(
          '[SYNC PRODUCTS ERROR] page=$page → arrêt propre',
          error: e,
          stackTrace: st,
        );
        break;
      }
    }

    // ✅ On marque la synchro comme réussie UNIQUEMENT si des données ont été chargées
    if (touched > 0) {
      await box.write(syncKey, true);
      log('[SYNC PRODUCTS] terminé avec succès ($touched)');
    } else {
      log('[SYNC PRODUCTS] aucun produit synchronisé');
    }

    return touched;
  }

  Future<int> syncFromOdooJsonRpc({int pageSize = 200}) async {
    final odoo = Get.find<OdooRpc>();
    await odoo.ensureAuthenticated();

    await ensureSchema();
    final db = await AppDb.instance;

    int touched = 0;
    int offset = 0;

    final fields = <String>[
      'id',
      'name',
      'default_code',
      'list_price',
      'standard_price',
      'qty_available',
    ];

    while (true) {
      final rows = await _withRetryHttpClose<List<Map<String, dynamic>>>((rpc) async {
        final result = await rpc.callKw(
          model: 'product.template',
          method: 'search_read',
          args: const [],
          kwargs: {
            'domain': [
              ['active', '=', true],
              ['sale_ok', '=', true],
              ['type', 'in', ['product', 'consu']],
            ],
            'fields': fields,
            'limit': pageSize,
            'offset': offset,
            'order': 'id asc',
            'context': {'lang': 'fr_FR'},
          },
        );

        if (result is List) {
          return result
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m as Map))
              .toList();
        }
        return const <Map<String, dynamic>>[];
      });

      if (rows.isEmpty) break;

      await db.transaction((txn) async {
        for (final r in rows) {
          final id = (r['id'] as num).toInt();

          await txn.insert(
            'PRODUCT',
            {
              'id': id,
              'company': AppConfig.companyIdInt,
              'product_name': (r['name'] ?? '').toString(),
              'product_code': (r['default_code'] ?? '').toString(),
              'product_price_unit': (r['list_price'] is num)
                  ? (r['list_price'] as num).toDouble()
                  : 0.0,
              'product_cost': (r['standard_price'] is num)
                  ? (r['standard_price'] as num).toDouble()
                  : 0.0,
              'product_qty': (r['qty_available'] is num)
                  ? (r['qty_available'] as num).toDouble()
                  : 0.0,
              'product_token': 'tmpl:$id',
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );

          touched++;
        }
      });

      offset += rows.length;
      await Future.delayed(const Duration(milliseconds: 120));
    }

    return touched;
  }

  Future<T> _withRetryHttpClose<T>(Future<T> Function(OdooRpc rpc) run) async {
    int attempts = 0;
    OdooRpc rpc = Get.find<OdooRpc>(); // ✅ INSTANCE UNIQUE

    while (true) {
      try {
        return await run(rpc);
      } on dio.DioException catch (e) {
        attempts++;
        final msg = e.error?.toString() ?? e.message ?? '';
        final isSocketClosed =
            msg.contains('Connection closed while receiving data') ||
                e.error is HttpException;

        if (attempts <= 3 && isSocketClosed) {
          // 🔁 on réessaie avec LA MÊME instance (session conservée)
          await Future.delayed(const Duration(milliseconds: 250));
          continue;
        }
        rethrow;
      }
    }
  }

}
