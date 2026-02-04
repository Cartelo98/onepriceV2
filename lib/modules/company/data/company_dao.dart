// lib/modules/company/data/company_dao.dart
import 'package:sqflite/sqflite.dart';

import '../../../core/db/app_db.dart';
import 'company_model.dart';

class CompanyDao {
  Future<Database> get _db async => AppDb.instance;

  // ----------------- SCHEMA -----------------
  Future<void> ensureSchema() async {
    final db = await _db;
    await CompanyTable.ensureSchema(db);
  }

  // ----------------- HELPERS -----------------
  Company _fromCursor(Map<String, Object?> row) {
    return Company.fromDb(row);
  }

  // ----------------- CRUD -----------------

  Future<Company?> getById(int id) async {
    final db = await _db;
    final res = await db.query(
      CompanyTable.table,
      columns: CompanyTable.columns,
      where: '${CompanyTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return _fromCursor(res.first);
  }

  Future<Company?> getByName(String name) async {
    final db = await _db;
    final res = await db.query(
      CompanyTable.table,
      columns: CompanyTable.columns,
      where: '${CompanyTable.companyName} = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return _fromCursor(res.first);
  }

  Future<List<Company>> getAll() async {
    final db = await _db;
    final res = await db.query(
      CompanyTable.table,
      columns: CompanyTable.columns,
      orderBy: CompanyTable.companyName,
    );
    return res.map(_fromCursor).toList();
  }

  Future<Company> insertCompany(Company cmp) async {
    final db = await _db;

    final id = await db.insert(
      CompanyTable.table,
      cmp.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return (await getById(id))!;
  }

  Future<Company> updateCompany(Company cmp) async {
    if (cmp.id == null) {
      throw ArgumentError('updateCompany() requires a company with non-null id');
    }

    final db = await _db;
    await db.update(
      CompanyTable.table,
      cmp.toMap()..remove('id'),
      where: '${CompanyTable.id} = ?',
      whereArgs: [cmp.id],
    );

    return (await getById(cmp.id!))!;
  }

  Future<List<Company>> getAllByWhere(String where, [List<Object?>? args]) async {
    final db = await _db;
    final res = await db.query(
      CompanyTable.table,
      columns: CompanyTable.columns,
      where: where,
      whereArgs: args,
    );
    return res.map(_fromCursor).toList();
  }

  Future<Company?> getByToken(String token) async {
    final db = await AppDb.instance;
    final rows = await db.query(
      CompanyTable.table,
      where: '${CompanyTable.companyToken} = ?',
      whereArgs: [token],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Company.fromDb(rows.first);
  }


  // ----------------- UP-SERT depuis /server/synchronized -----------------
  /// Equivalent de insertCompany dans ton DaoCompanyManager :
  /// - s'il existe déjà (par name) → update
  /// - sinon → insert
  Future<Company> upsertFromServerJson(Map<String, dynamic> json) async {
    // Ce JSON correspond au compObject de ton ancien code :
    // compObject.get("name"), "sigle", "street", "phone", "email", "zip", "token", "website", "registre", "vat"

    final db = await _db;

    final name = (json['name'] ?? '').toString();
    final existing = await getByName(name);

    final company = Company(
      id: existing?.id,
      companyName: name,
      companySigle: json['sigle']?.toString(),
      companyAddress: json['street']?.toString(),
      companyTel: json['phone']?.toString(),
      companyEmail: json['email']?.toString(),
      companyZip: json['zip']?.toString(),
      companyWebsite: json['website']?.toString(),
      companyRegistre: json['registre']?.toString(),
      companyVat: json['vat']?.toString(),
      fichierLogo: json['fichier_logo']?.toString(), // si dispo
      companyToken: json['token']?.toString(),
    );

    if (existing == null) {
      final id = await db.insert(
        CompanyTable.table,
        company.toMap()..remove('id'),
      );
      return (await getById(id))!;
    } else {
      await db.update(
        CompanyTable.table,
        company.toMap()..remove('id'),
        where: '${CompanyTable.id} = ?',
        whereArgs: [existing.id],
      );
      return (await getById(existing.id!))!;
    }
  }



  /// ✅ Upsert minimal par token (utile quand la table COMPANY est vide)
  /// - si token existe : update
  /// - sinon : insert
  Future<Company> upsertByToken(Company cmp) async {
    final token = (cmp.companyToken ?? '').trim();
    if (token.isEmpty) {
      throw ArgumentError('upsertByToken() requires non-empty companyToken');
    }

    await ensureSchema();

    final existing = await getByToken(token);

    if (existing == null) {
      // insert
      return insertCompany(cmp);
    }

    // update sur la ligne existante (on garde l'id existant)
    final merged = cmp.copyWith(id: existing.id);
    return updateCompany(merged);
  }

}
