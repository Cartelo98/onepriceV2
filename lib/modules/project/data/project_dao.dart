import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'project_model.dart';

class ProjectDao {
  Future<void> ensureSchema() async {
    final db = await AppDb.instance;
    await db.execute(ProjectTable.createTableSql);
  }

  // CREATE
  Future<int> insert(Project p) async {
    final db = await AppDb.instance;
    final map = p.toMap()..remove(ProjectTable.id);
    return await db.insert(ProjectTable.table, map);
  }

  Future<void> insertMany(List<Project> list) async {
    if (list.isEmpty) return;
    final db = await AppDb.instance;
    await db.transaction((txn) async {
      for (final p in list) {
        await txn.insert(ProjectTable.table, p.toMap()..remove(ProjectTable.id));
      }
    });
  }

  // READ
  Future<Project?> getById(int id) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      ProjectTable.table,
      columns: ProjectTable.columns,
      where: '${ProjectTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Project.fromJsonDB(rows.first);
  }

  Future<Project?> getByToken(String token) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      ProjectTable.table,
      columns: ProjectTable.columns,
      where: '${ProjectTable.projectToken} = ?',
      whereArgs: [token],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Project.fromJsonDB(rows.first);
  }

  Future<List<Project>> getAll({String? orderBy}) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      ProjectTable.table,
      columns: ProjectTable.columns,
      orderBy: orderBy,
    );
    return rows.map(Project.fromJsonDB).toList();
  }

  Future<List<Project>> getAllWhere(
      String whereEx,
      List<Object?> whereArgsEx, {
        String? orderBy,
        int? limit,
        int? offset,
      }) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      ProjectTable.table,
      columns: ProjectTable.columns,
      where: whereEx,
      whereArgs: whereArgsEx,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    return rows.map(Project.fromJsonDB).toList();
  }

  // UPDATE
  Future<int> update(Project p) async {
    if (p.id == null) {
      throw ArgumentError('update() nécessite un id non nul');
    }
    final db = await AppDb.instance;
    return await db.update(
      ProjectTable.table,
      p.toMap(),
      where: '${ProjectTable.id} = ?',
      whereArgs: [p.id],
    );
  }

  // DELETE
  Future<int> deleteById(int id) async {
    final db = await AppDb.instance;
    return await db.delete(
      ProjectTable.table,
      where: '${ProjectTable.id} = ?',
      whereArgs: [id],
    );
  }

  // COUNT
  Future<int> countAll() async {
    final db = await AppDb.instance;
    final res = await db.rawQuery('SELECT COUNT(*) AS c FROM ${ProjectTable.table}');
    if (res.isNotEmpty) {
      final v = res.first['c'];
      if (v is int) return v;
      return int.tryParse('$v') ?? 0;
    }
    return 0;
  }

  /// Upsert par project_token si présent; sinon par id; sinon insert.
  Future<int> upsertByToken(Project p) async {
    final t = (p.projectToken ?? '').trim();
    if (t.isEmpty) {
      if (p.id != null) {
        final exists = await getById(p.id!) != null;
        return exists ? await update(p) : await insert(p);
      }
      return await insert(p);
    }
    final existing = await getByToken(t);
    if (existing == null) return await insert(p);
    return await update(p.copyWith(id: existing.id));
  }
}
