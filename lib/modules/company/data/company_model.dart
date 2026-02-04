// lib/modules/company/data/company_model.dart
import 'package:sqflite/sqflite.dart';

class Company {
  final int? id;
  final String? companyName;
  final String? companySigle;
  final String? companyAddress;
  final String? companyTel;
  final String? fichierLogo;
  final String? companyEmail;
  final String? companyZip;
  final String? companyToken;
  final String? companyWebsite;
  final String? companyRegistre;
  final String? companyVat;

  const Company({
    this.id,
    this.companyName,
    this.companySigle,
    this.companyAddress,
    this.companyTel,
    this.fichierLogo,
    this.companyEmail,
    this.companyZip,
    this.companyToken,
    this.companyWebsite,
    this.companyRegistre,
    this.companyVat,
  });

  // ---------- Helpers parsing ----------
  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static int? _int(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString().trim());
  }

  // ---------- Row SQLite -> Model ----------
  factory Company.fromDb(Map<String, Object?> m) {
    return Company(
      id: _int(m['id']),
      companyName: _str(m['company_name']),
      companySigle: _str(m['company_sigle']),
      companyAddress: _str(m['company_address']),
      companyTel: _str(m['company_tel']),
      fichierLogo: _str(m['fichier_logo']),
      companyEmail: _str(m['company_email']),
      companyZip: _str(m['company_zip']),
      companyToken: _str(m['company_token']),
      companyWebsite: _str(m['company_website']),
      companyRegistre: _str(m['company_registre']),
      companyVat: _str(m['company_vat']),
    );
  }

  // ---------- Map -> SQLite ----------
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'company_name': companyName,
      'company_sigle': companySigle,
      'company_address': companyAddress,
      'company_tel': companyTel,
      'fichier_logo': fichierLogo,
      'company_email': companyEmail,
      'company_zip': companyZip,
      'company_token': companyToken,
      'company_website': companyWebsite,
      'company_registre': companyRegistre,
      'company_vat': companyVat,
    };
  }

  Company copyWith({
    int? id,
    String? companyName,
    String? companySigle,
    String? companyAddress,
    String? companyTel,
    String? fichierLogo,
    String? companyEmail,
    String? companyZip,
    String? companyToken,
    String? companyWebsite,
    String? companyRegistre,
    String? companyVat,
  }) {
    return Company(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      companySigle: companySigle ?? this.companySigle,
      companyAddress: companyAddress ?? this.companyAddress,
      companyTel: companyTel ?? this.companyTel,
      fichierLogo: fichierLogo ?? this.fichierLogo,
      companyEmail: companyEmail ?? this.companyEmail,
      companyZip: companyZip ?? this.companyZip,
      companyToken: companyToken ?? this.companyToken,
      companyWebsite: companyWebsite ?? this.companyWebsite,
      companyRegistre: companyRegistre ?? this.companyRegistre,
      companyVat: companyVat ?? this.companyVat,
    );
  }
}

// =========================
//   Table & Schema helper
// =========================
class CompanyTable {
  static const table = 'COMPANY';

  static const id = 'id';
  static const companyName = 'company_name';
  static const companySigle = 'company_sigle';
  static const companyAddress = 'company_address';
  static const companyTel = 'company_tel';
  static const fichierLogo = 'fichier_logo';
  static const companyEmail = 'company_email';
  static const companyZip = 'company_zip';
  static const companyWebsite = 'company_website';
  static const companyRegistre = 'company_registre';
  static const companyVat = 'company_vat';
  static const companyToken = 'company_token';

  static const columns = <String>[
    id,
    companyName,
    companySigle,
    companyAddress,
    companyTel,
    fichierLogo,
    companyEmail,
    companyZip,
    companyWebsite,
    companyRegistre,
    companyVat,
    companyToken,
  ];

  static const createTable = '''
CREATE TABLE IF NOT EXISTS $table (
  $id INTEGER PRIMARY KEY AUTOINCREMENT,
  $companyName    TEXT,
  $companySigle   TEXT DEFAULT NULL,
  $companyAddress TEXT DEFAULT NULL,
  $companyTel     TEXT DEFAULT NULL,
  $companyEmail   TEXT DEFAULT NULL,
  $companyZip     TEXT DEFAULT NULL,
  $companyWebsite TEXT DEFAULT NULL,
  $companyRegistre TEXT DEFAULT NULL,
  $companyVat     TEXT DEFAULT NULL,
  $fichierLogo    TEXT DEFAULT NULL,
  $companyToken   TEXT
);
''';

  static Future<void> ensureSchema(Database db) async {
    await db.execute(createTable);
    // 👉 ici tu peux ajouter des index si tu veux :
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_${table}_token ON $table($companyToken);',
    );
  }
}
