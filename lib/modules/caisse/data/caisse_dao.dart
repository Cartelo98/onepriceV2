// data/caisse_dao.dart
import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'caisse_model.dart';

class JournalDao {
  Future<void> ensureSchema() async {
    final db = await AppDb.instance;
    await db.execute(JournalTable.createTable);
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_${JournalTable.table}_token
      ON ${JournalTable.table}(${JournalTable.token});
    ''');
  }

  Future<Journal?> getById(int id) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      JournalTable.table,
      columns: JournalTable.columns,
      where: '${JournalTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Journal.fromJsonDB(rows.first);
  }

  Future<Journal?> getByToken(String token) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      JournalTable.table,
      columns: JournalTable.columns,
      where: '${JournalTable.token} = ?',
      whereArgs: [token],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Journal.fromJsonDB(rows.first);
  }

  Future<Journal> insert(Journal j) async {
    final db = await AppDb.instance;
    final id = await db.insert(
      JournalTable.table,
      j.toMap()..remove(JournalTable.id),
      conflictAlgorithm: ConflictAlgorithm.ignore, // en cas de doublon token
    );
    return j.copyWith(id: id == 0 ? j.id : id);
  }

  // List<Journal> filterCommercialCaisseByCity(
  //     List<Journal> allCaisses,
  //     String city,
  //     ) {
  //   final c = city.toLowerCase();
  //
  //   return allCaisses.where((j) {
  //     final name = (j.name ?? '').toLowerCase();
  //
  //     return name.startsWith('recette commerciale') &&
  //         name.contains(c);
  //   }).toList();
  // }


  Future<Journal> update(Journal j) async {
    if (j.id == null) return j;
    final db = await AppDb.instance;
    await db.update(
      JournalTable.table,
      j.toMap()..remove(JournalTable.id),
      where: '${JournalTable.id} = ?',
      whereArgs: [j.id],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return j;
  }

  Future<List<Journal>> all() async {
    final db = await AppDb.instance;
    final rows = await db.query(
      JournalTable.table,
      orderBy: '${JournalTable.name} COLLATE NOCASE ASC',
    );
    return rows.map((e) => Journal.fromJsonDB(e)).toList();
  }

  Future<List<Journal>> search(String q) async {
    final db = await AppDb.instance;
    final like = '%$q%';
    final rows = await db.query(
      JournalTable.table,
      where: '${JournalTable.name} LIKE ? OR ${JournalTable.token} LIKE ?',
      whereArgs: [like, like],
      orderBy: '${JournalTable.name} COLLATE NOCASE ASC',
    );
    return rows.map((e) => Journal.fromJsonDB(e)).toList();
  }

  Future<int> count() async {
    final db = await AppDb.instance;
    final v = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM ${JournalTable.table}'),
    );
    return v ?? 0;
  }

  Future<List<Journal>> getAll() async {
    final db = await AppDb.instance;
    final rows = await db.query(
      JournalTable.table,
      columns: JournalTable.columns,
      orderBy: '${JournalTable.name} COLLATE NOCASE ASC',
    );
    return rows.map((m) => Journal.fromJsonDB(m)).toList();
  }

  Future<void> upsertMany(List<Journal> items) async {
    if (items.isEmpty) return;
    final db = await AppDb.instance;
    await db.transaction((txn) async {
      for (final j in items) {
        final token = j.token?.trim();
        if (token == null || token.isEmpty) continue;

        final rows = await txn.query(
          JournalTable.table,
          columns: [JournalTable.id],
          where: '${JournalTable.token} = ?',
          whereArgs: [token],
          limit: 1,
        );

        if (rows.isEmpty) {
          await txn.insert(
            JournalTable.table,
            j.toMap()..remove(JournalTable.id),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } else {
          final id = (rows.first[JournalTable.id] as num).toInt();
          await txn.update(
            JournalTable.table,
            j.toMap()..remove(JournalTable.id),
            where: '${JournalTable.id} = ?',
            whereArgs: [id],
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }
}
