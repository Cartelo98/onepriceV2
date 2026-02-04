import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'task_model.dart';

class TaskDao {
  // CREATE
  Future<int> insert(Task t) async {
    final db = await AppDb.instance;
    return db.insert(TaskTable.table, t.toMap()..remove(TaskTable.id));
  }

  Future<void> insertMany(List<Task> list) async {
    if (list.isEmpty) return;
    final db = await AppDb.instance;
    await db.transaction((txn) async {
      for (final t in list) {
        await txn.insert(TaskTable.table, t.toMap()..remove(TaskTable.id));
      }
    });
  }

  // READ
  Future<Task?> getById(int id) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      TaskTable.table,
      columns: TaskTable.columns,
      where: '${TaskTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Task.fromJsonDB(rows.first);
  }

  /// whereEx: "company = ? AND project = ?" ; whereArgs: [1, 12]
  Future<Task?> getOneWhere(String whereEx, List<Object?> whereArgs) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      TaskTable.table,
      columns: TaskTable.columns,
      where: whereEx,
      whereArgs: whereArgs,
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Task.fromJsonDB(rows.first);
  }

  Future<List<Task>> getAll({String? orderBy}) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      TaskTable.table,
      columns: TaskTable.columns,
      orderBy: orderBy,
    );
    return rows.map(Task.fromJsonDB).toList();
  }

  Future<List<Task>> getAllWhere(
      String whereEx,
      List<Object?> whereArgs, {
        String? orderBy,
        int? limit,
        int? offset,
      }) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      TaskTable.table,
      columns: TaskTable.columns,
      where: whereEx,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    return rows.map(Task.fromJsonDB).toList();
  }

  // UPDATE
  Future<int> update(Task t) async {
    if (t.id == null) throw ArgumentError('update() nécessite un id');
    final db = await AppDb.instance;
    return db.update(
      TaskTable.table,
      t.toMap(),
      where: '${TaskTable.id} = ?',
      whereArgs: [t.id],
    );
  }

  // DELETE
  Future<int> deleteById(int id) async {
    final db = await AppDb.instance;
    return db.delete(TaskTable.table, where: '${TaskTable.id} = ?', whereArgs: [id]);
  }

  Future<int> deleteWhere(String whereEx, List<Object?> whereArgs) async {
    final db = await AppDb.instance;
    return db.delete(TaskTable.table, where: whereEx, whereArgs: whereArgs);
  }

  // COUNT
  Future<int> countAll() async {
    final db = await AppDb.instance;
    final res = await db.rawQuery('SELECT COUNT(*) AS c FROM ${TaskTable.table}');
    if (res.isNotEmpty) {
      final v = res.first['c'];
      if (v is int) return v;
      return int.tryParse('$v') ?? 0;
    }
    return 0;
  }
}
