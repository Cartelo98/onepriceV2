// lib/modules/audit/data/audit_dao.dart
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';

class AuditDao {
  Future<void> ensureSchema() async {
    final db = await AppDb.instance;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS AUDIT_LOG(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT,
        entity_id INTEGER,
        action TEXT,             -- 'DELETE','UPDATE','INSERT'
        before_json TEXT,
        after_json TEXT,
        at INTEGER,
        by_user TEXT
      );
    ''');
    await _try(db.execute('CREATE INDEX IF NOT EXISTS idx_audit_table ON AUDIT_LOG(table_name);'));
    await _try(db.execute('CREATE INDEX IF NOT EXISTS idx_audit_at ON AUDIT_LOG(at);'));
  }

  Future<void> _try(Future<void> f) async { try { await f; } catch (_) {} }

  Future<void> log({
    required String table,
    required int? entityId,
    required String action,
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
    String? by,
  }) async {
    final db = await AppDb.instance;
    await db.insert('AUDIT_LOG', {
      'table_name': table,
      'entity_id': entityId,
      'action': action,
      'before_json': before == null ? null : jsonEncode(before),
      'after_json': after == null ? null : jsonEncode(after),
      'at': DateTime.now().millisecondsSinceEpoch,
      'by_user': by,
    });
  }

  Future<List<Map<String, dynamic>>> last(int limit) async {
    final db = await AppDb.instance;
    return db.query('AUDIT_LOG', orderBy: 'at DESC', limit: limit);
  }
}
