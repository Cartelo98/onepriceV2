// lib/modules/partners/data/partner_dao.dart
import 'dart:async';
import 'dart:io';

import 'package:sqflite/sqflite.dart';
import 'package:dio/dio.dart' as dio;

import '../../../core/db/app_db.dart';
import '../../../core/network/odoo_rpc.dart';
import 'partner_model.dart';
import 'package:get/get.dart';


class PartnerDao {
  Future<void> ensureSchema() async {
    final db = await AppDb.instance;
    await db.execute(ResPartnerTable.createTable);
    await ResPartnerTable.ensureNewColumns(db);   // ✅ inclut partner_token
    await ResPartnerTable.ensureIndexes(db);
    await ResPartnerTable.backfillDefaults(db);
  }

  // (optionnel) pour debug rapide
  Future<void> debugColumns() async {
    final db = await AppDb.instance;
    final cols = await db.rawQuery("PRAGMA table_info(${ResPartnerTable.table});");
    // ignore: avoid_print
    print('[RESPARTNER COLS] ${cols.map((e) => e['name']).toList()}');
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

  /// 🔢 Nombre de contacts affectés à un utilisateur
  /// - admin : voit tout
  /// - commercial / promotrice : seulement ses clients
  Future<int> countByUser(int userId) async {
    await ensureSchema();
    final db = await AppDb.instance;

    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM ${ResPartnerTable.table} WHERE user_id = ?',
      [userId],
    );

    return Sqflite.firstIntValue(res) ?? 0;
  }




  Future<int> syncFromOdooJsonRpc({int pageSize = 200}) async {
    await ensureSchema();
    final db = await AppDb.instance;

    int touched = 0;
    int offset = 0;

    final fields = <String>[
      'id',
      'name',
      'email',
      'phone',
      'street',
      'user_id',
      'city',
      'company_type',
      'customer_rank',
      'supplier_rank',
    ];

    while (true) {
      final rows = await _withRetryHttpClose<List<Map<String, dynamic>>>((rpc) async {
        final result = await rpc.callKw(
          model: 'res.partner',
          method: 'search_read',
          args: const [],
          kwargs: {
            'domain': [],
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
            ResPartnerTable.table,
            {
              'id': id,
              'nom': (r['name'] ?? '').toString(),
              'email': (r['email'] ?? '').toString(),
              'phone': (r['phone'] ?? '').toString(),
              'street': (r['street'] ?? '').toString(),
              'city': (r['city'] ?? '').toString(),
              'user_id': r['user_id'] is List ? r['user_id'][0] : null,
              'company_type': (r['company_type'] ?? '').toString(),
              'customer_rank': (r['customer_rank'] ?? 0) is num
                  ? (r['customer_rank'] as num).toInt()
                  : 0,
              'supplier_rank': (r['supplier_rank'] ?? 0) is num
                  ? (r['supplier_rank'] as num).toInt()
                  : 0,
              // partner_token reste NULL ici (normal)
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

  // -------------------- UPSERT --------------------
  Future<void> upsertMany(List<ResPartner> items) async {
    if (items.isEmpty) return;
    await ensureSchema();

    final db = await AppDb.instance;
    await db.transaction((txn) async {
      for (final p in items) {
        final token = (p.partnerToken ?? '').trim();

        if (token.isNotEmpty) {
          final r = await txn.query(
            ResPartnerTable.table,
            columns: [ResPartnerTable.id],
            where: '${ResPartnerTable.partnerToken} = ?',
            whereArgs: [token],
            limit: 1,
          );
          if (r.isEmpty) {
            await txn.insert(ResPartnerTable.table, p.toMap()..remove('id'));
          } else {
            final id = (r.first[ResPartnerTable.id] as num).toInt();
            await txn.update(
              ResPartnerTable.table,
              p.copyWith(id: id).toMap(),
              where: '${ResPartnerTable.id} = ?',
              whereArgs: [id],
            );
          }
        } else if (p.id != null) {
          final r = await txn.query(
            ResPartnerTable.table,
            columns: [ResPartnerTable.id],
            where: '${ResPartnerTable.id} = ?',
            whereArgs: [p.id],
            limit: 1,
          );
          if (r.isEmpty) {
            await txn.insert(ResPartnerTable.table, p.toMap());
          } else {
            await txn.update(
              ResPartnerTable.table,
              p.toMap(),
              where: '${ResPartnerTable.id} = ?',
              whereArgs: [p.id],
            );
          }
        } else {
          await txn.insert(ResPartnerTable.table, p.toMap()..remove('id'));
        }
      }
    });
  }

  /// 🔍 Récupère le partner correspondant à l'utilisateur connecté
  /// Stratégie:
  /// 1) email = login
  /// 2) nom contient login (fallback)
  Future<ResPartner?> getByLoginOrEmail(String login) async {
    await ensureSchema();
    final db = await AppDb.instance;

    final l = login.trim().toLowerCase();

    // 1️⃣ tentative par email
    final byEmail = await db.query(
      ResPartnerTable.table,
      columns: ResPartnerTable.columns,
      where: 'LOWER(${ResPartnerTable.email}) = ?',
      whereArgs: [l],
      limit: 1,
    );
    if (byEmail.isNotEmpty) {
      return ResPartner.fromJsonDB(byEmail.first);
    }

    // 2️⃣ fallback par nom
    final byName = await db.query(
      ResPartnerTable.table,
      columns: ResPartnerTable.columns,
      where: 'LOWER(${ResPartnerTable.nom}) LIKE ?',
      whereArgs: ['%$l%'],
      limit: 1,
    );
    if (byName.isNotEmpty) {
      return ResPartner.fromJsonDB(byName.first);
    }

    return null;
  }


  // -------------------- CRUD --------------------
  Future<int> insert(ResPartner p) async {
    await ensureSchema();
    final db = await AppDb.instance;
    final map = p.toMap()..remove(ResPartnerTable.id);
    return db.insert(ResPartnerTable.table, map);
  }

  Future<ResPartner?> getById(int id) async {
    await ensureSchema();
    final db = await AppDb.instance;
    final rows = await db.query(
      ResPartnerTable.table,
      columns: ResPartnerTable.columns,
      where: '${ResPartnerTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ResPartner.fromJsonDB(rows.first);
  }

  Future<ResPartner?> getByToken(String token) async {
    await ensureSchema();
    final db = await AppDb.instance;
    final rows = await db.query(
      ResPartnerTable.table,
      columns: ResPartnerTable.columns,
      where: '${ResPartnerTable.partnerToken} = ?',
      whereArgs: [token],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ResPartner.fromJsonDB(rows.first);
  }

  Future<int> update(ResPartner p) async {
    await ensureSchema();
    if (p.id == null) {
      throw ArgumentError('update() nécessite un id non nul');
    }
    final db = await AppDb.instance;
    return db.update(
      ResPartnerTable.table,
      p.toMap(),
      where: '${ResPartnerTable.id} = ?',
      whereArgs: [p.id],
    );
  }

  /// ✅ helper ultra simple: set token sans toucher le reste
  Future<int> setPartnerToken({
    required int partnerId,
    required String token,
  }) async {
    await ensureSchema();
    final db = await AppDb.instance;
    return db.update(
      ResPartnerTable.table,
      {ResPartnerTable.partnerToken: token},
      where: '${ResPartnerTable.id} = ?',
      whereArgs: [partnerId],
    );
  }

  Future<int> deleteById(int id) async {
    await ensureSchema();
    final db = await AppDb.instance;
    return db.delete(
      ResPartnerTable.table,
      where: '${ResPartnerTable.id} = ?',
      whereArgs: [id],
    );
  }

  Future<List<ResPartner>> getAllWhere(
      String whereEx,
      List<Object?> whereArgsEx, {
        String? orderBy,
        int? limit,
        int? offset,
      }) async {
    await ensureSchema();
    final db = await AppDb.instance;
    final hasPlaceholders = whereEx.contains('?');
    final rows = await db.query(
      ResPartnerTable.table,
      columns: ResPartnerTable.columns,
      where: whereEx.isNotEmpty ? whereEx : null,
      whereArgs: hasPlaceholders ? whereArgsEx : null,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    return rows.map((m) => ResPartner.fromJsonDB(m)).toList();
  }

  Future<List<ResPartner>> getAll() async {
    return getAllWhere('1=1', const []);
  }

  Future<Map<String, int>> segmentedCounters({String? city}) async {
    Future<int> _count(String where, [List<Object?> args = const []]) async { final db = await AppDb.instance; final res = await db.rawQuery( 'SELECT COUNT(*) AS c FROM ${ResPartnerTable.table} WHERE $where', args, ); return Sqflite.firstIntValue(res) ?? 0; } final total = await _count('1=1'); final withPhone = await _count('${ResPartnerTable.phone} IS NOT NULL AND ${ResPartnerTable.phone} <> ""'); final withEmail = await _count('${ResPartnerTable.email} IS NOT NULL AND ${ResPartnerTable.email} <> ""'); final customers = await _count('${ResPartnerTable.customerRank} > 0'); final suppliers = await _count('${ResPartnerTable.supplierRank} > 0'); final persons = await _count('${ResPartnerTable.companyType} = "person"'); final companies = await _count('${ResPartnerTable.companyType} = "company"'); final inCity = (city == null || city.trim().isEmpty) ? 0 : await _count('${ResPartnerTable.city} LIKE ?', ['%${city.trim()}%']); return { 'total': total, 'with_phone': withPhone, 'with_email': withEmail, 'customers': customers, 'suppliers': suppliers, 'persons': persons, 'companies': companies, 'in_city': inCity, }; }

  Future<int> countAll() async => _countWhere('1=1');
  Future<int> _countWhere(String where, [List<Object?> args = const []]) async { final db = await AppDb.instance; final res = await db.rawQuery('SELECT COUNT(*) AS c FROM ${ResPartnerTable.table} WHERE $where', args); return Sqflite.firstIntValue(res) ?? 0; }
}
