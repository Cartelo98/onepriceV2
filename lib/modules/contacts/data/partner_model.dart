// lib/modules/partners/data/partner_model.dart
import 'package:sqflite/sqflite.dart';
import 'package:characters/characters.dart';

class ResPartner {
  final int? id;
  final String? nom;
  final String? ref;
  final String? cniCsPassport;
  final String? phone;
  final String? email;

  final int? customerRank;
  final int? supplierRank;
  final String? companyType;
  final int? userId; // ✅ COMMERCIAL / PROMOTRICE


  final String? partnerToken;
  final String? state;
  final String? latitude;
  final String? longitude;
  final String? societe;
  final String? imgCniCsPassport;
  final String? zone;
  final String? street;
  final String? city;
  final int? company;
  final double? solde;

  final String? type;

  const ResPartner({
    required this.id,
    required this.nom,
    required this.ref,
    required this.cniCsPassport,
    required this.phone,
    required this.email,
    required this.type,
    required this.partnerToken,
    required this.state,
    required this.latitude,
    required this.longitude,
    required this.userId, // ✅
    required this.societe,
    required this.imgCniCsPassport,
    required this.zone,
    required this.street,
    required this.city,
    required this.company,
    required this.solde,
    required this.customerRank,
    required this.supplierRank,
    required this.companyType,
  });

  // ---- Helpers parsing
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

  static double? _dbl(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString().trim().replaceAll(',', '.');
    return double.tryParse(s);
  }

  static T? _first<T>(Map m, List<String> keys) {
    for (final k in keys) {
      if (m.containsKey(k) && m[k] != null) {
        final v = m[k];
        if (v is T) return v;
        return m[k] as T?;
      }
    }
    return null;
  }

  static int _coerceRank(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v > 0 ? v.toInt() : 0;
    final s = v.toString().toLowerCase().trim();
    if (s == 'true' || s == '1' || s == 'yes') return 1;
    if (s == 'false' || s == '0' || s.isEmpty) return 0;
    final n = int.tryParse(s);
    return (n ?? 0) > 0 ? 1 : 0;
  }

  static String? _coerceCompanyType(dynamic companyType, dynamic isCompany) {
    final s = companyType?.toString().toLowerCase().trim();
    if (s == 'person' || s == 'company') return s;
    final ic = isCompany?.toString().toLowerCase().trim();
    if (ic == 'true' || ic == '1') return 'company';
    if (ic == 'false' || ic == '0') return 'person';
    return null;
  }

  static String? _m2oLabel(dynamic v) {
    if (v == null) return null;
    if (v is List && v.length >= 2) return _str(v[1]);
    if (v is Map) return _str(v['display_name'] ?? v['name']);
    return null;
  }

  static int? _m2oId(dynamic v) {
    if (v == null) return null;
    if (v is List && v.isNotEmpty) return _int(v[0]);
    if (v is Map) return _int(v['id']);
    return _int(v);
  }

  // ---- JSON API -> Model
  factory ResPartner.fromJsonAPI(Map<String, dynamic> json) {
    final customer = _coerceRank(_first(json, ['customer_rank', 'customer']));
    final supplier = _coerceRank(_first(json, ['supplier_rank', 'supplier']));
    final compType = _coerceCompanyType(
      _first(json, ['company_type', 'companyType']),
      _first(json, ['is_company']),
    );

    final stateId = json['state_id'];
    final stateLabel = _m2oLabel(stateId);
    final compId = _m2oId(json['company_id']);
    final userId = _m2oId(json['user_id']);


    final lat = _str(_first(json, ['partner_latitude', 'latitude', 'lat']));
    final lon = _str(_first(json, ['partner_longitude', 'longitude', 'lng', 'lon']));

    return ResPartner(
      id: _int(_first(json, ['id'])),
      nom: _str(_first(json, ['nom', 'name'])),
      ref: _str(_first(json, ['ref'])),
      cniCsPassport: _str(_first(json, ['x_cni_cs_passport', 'cni_cs_passport'])),
      phone: _str(_first(json, ['phone'])),
      email: _str(_first(json, ['email'])),
      type: _str(_first(json, ['type'])) ?? 'contact',
      partnerToken: _str(_first(json, ['partner_token', 'token'])),
      state: stateLabel,
      latitude: lat,
      longitude: lon,
      userId: userId,
      societe: _str(_first(json, ['x_societe', 'societe', 'company_name', 'company_display'])),
      imgCniCsPassport: _str(_first(json, ['x_img_cni_cs_passport', 'img_cni_cs_passport'])),
      zone: _str(_first(json, ['x_zone', 'zone'])),
      street: _str(_first(json, ['street', 'address', 'address1'])),
      city: _str(_first(json, ['city'])),

      company: compId,
      solde: _dbl(_first(json, ['x_solde', 'balance', 'solde'])),
      customerRank: customer,
      supplierRank: supplier,
      companyType: compType,
    );
  }

  // ---- Row SQLite -> Model
  factory ResPartner.fromJsonDB(Map<String, Object?> m) {
    return ResPartner(
      id: _int(m['id']),
      nom: _str(m['nom']),
      ref: _str(m['ref']),
      cniCsPassport: _str(m['cni_cs_passport']),
      phone: _str(m['phone']),
      email: _str(m['email']),
      type: _str(m['type']),
      partnerToken: _str(m['partner_token']),
      state: _str(m['state']),
      latitude: _str(m['latitude']),
      longitude: _str(m['longitude']),
      societe: _str(m['societe']),
      imgCniCsPassport: _str(m['img_cni_cs_passport']),
      zone: _str(m['zone']),
      street: _str(m['street']),
      userId: _int(m['user_id']),
      city: _str(m['city']),
      company: _int(m['company']),
      solde: _dbl(m['solde']),
      customerRank: _int(m['customer_rank']) ?? 0,
      supplierRank: _int(m['supplier_rank']) ?? 0,
      companyType: _str(m['company_type']),
    );
  }

  Map<String, Object?> toMap() {
    final ct = companyType?.toLowerCase().trim();
    final normCt = (ct == 'person' || ct == 'company') ? ct : null;

    return {
      'id': id,
      'nom': nom,
      'ref': ref,
      'cni_cs_passport': cniCsPassport,
      'phone': phone,
      'email': email,
      'type': type,
      'partner_token': partnerToken, // ✅
      'state': state,
      'latitude': latitude,
      'longitude': longitude,
      'societe': societe,
      'img_cni_cs_passport': imgCniCsPassport,
      'zone': zone,
      'street': street,
      'user_id': userId,
      'city': city,
      'company': company,
      'solde': solde,
      'customer_rank': customerRank ?? 0,
      'supplier_rank': supplierRank ?? 0,
      'company_type': normCt,
    };
  }

  ResPartner copyWith({
    int? id,
    String? nom,
    String? ref,
    String? cniCsPassport,
    String? phone,
    String? email,
    String? type,
    String? partnerToken,
    String? state,
    String? latitude,
    String? longitude,
    String? societe,
    String? imgCniCsPassport,
    String? zone,
    String? street,
    String? city,
    int? userId,
    int? company,
    double? solde,
    int? customerRank,
    int? supplierRank,
    String? companyType,
  }) {
    return ResPartner(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      ref: ref ?? this.ref,
      cniCsPassport: cniCsPassport ?? this.cniCsPassport,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      customerRank: customerRank ?? this.customerRank,
      supplierRank: supplierRank ?? this.supplierRank,
      companyType: companyType ?? this.companyType,
      partnerToken: partnerToken ?? this.partnerToken, // ✅
      state: state ?? this.state,
      userId: userId ?? this.userId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      societe: societe ?? this.societe,
      imgCniCsPassport: imgCniCsPassport ?? this.imgCniCsPassport,
      zone: zone ?? this.zone,
      street: street ?? this.street,
      city: city ?? this.city,
      company: company ?? this.company,
      solde: solde ?? this.solde,
      type: type ?? this.type,
    );
  }
}

// -------------------- Helpers UI pratiques --------------------
extension ResPartnerHelpers on ResPartner {
  bool get hasPhone => (phone ?? '').trim().isNotEmpty;
  bool get hasEmail => (email ?? '').trim().isNotEmpty;

  bool get isCustomer => (customerRank ?? 0) > 0;
  bool get isSupplier => (supplierRank ?? 0) > 0;

  String? get companyTypeNorm {
    final s = companyType?.trim().toLowerCase();
    if (s == 'company' || s == 'person') return s;
    return null;
  }

  String get displayCompanyType {
    final ct = companyTypeNorm;
    if (ct == 'company') return 'Société';
    if (ct == 'person') return 'Personne';
    return 'Inconnu';
  }

  String get displayName =>
      (nom?.trim().isNotEmpty == true) ? nom!.trim() : '(Sans nom)';

  String get initials {
    final s = displayName.trim();
    if (s.isEmpty) return '?';
    final parts = s.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.length == 1) {
      return parts.first.characters.first.toUpperCase();
    }
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  String get displayCompanyId => (company != null) ? 'Société #${company!}' : 'Aucune société';

  String get primaryLine {
    final parts = <String>[];
    parts.add(displayName);
    if (isCustomer) parts.add('Client');
    if (isSupplier) parts.add('Fourn.');
    final ct = companyTypeNorm;
    if (ct != null) parts.add(ct == 'company' ? 'Société' : 'Personne');
    return parts.join(' • ');
  }

  String get secondaryLine {
    final parts = <String>[];
    if (hasPhone) parts.add(phone!);
    if (hasEmail) parts.add(email!);
    if ((city ?? '').isNotEmpty) parts.add(city!);
    return parts.join(' · ');
  }

  String get displayRef => (ref?.isNotEmpty == true) ? ref! : (partnerToken ?? '');
}

class ResPartnerTable {
  static const table = 'RESPARTNER';

  static const id = 'id';
  static const nom = 'nom';
  static const ref = 'ref';
  static const phone = 'phone';
  static const email = 'email';
  static const type = 'type';
  static const state = 'state';
  static const latitude = 'latitude';
  static const longitude = 'longitude';
  static const societe = 'societe';
  static const cniCsPassport = 'cni_cs_passport';
  static const imgCniCsPassport = 'img_cni_cs_passport';
  static const zone = 'zone';
  static const street = 'street';
  static const city = 'city';
  static const company = 'company';
  static const solde = 'solde';
  static const partnerToken = 'partner_token';
  static const customerRank = 'customer_rank';
  static const supplierRank = 'supplier_rank';
  static const companyType = 'company_type';

  static const columns = <String>[
    id,
    nom,
    ref,
    phone,
    email,
    zone,
    street,
    city,
    partnerToken,
    type,
    company,
    solde,
    state,
    latitude,
    longitude,
    societe,
    cniCsPassport,
    imgCniCsPassport,
    customerRank,
    supplierRank,
    companyType,
  ];

  static const createTable = '''
CREATE TABLE IF NOT EXISTS $table (
  $id INTEGER PRIMARY KEY AUTOINCREMENT,
  $nom TEXT,
  $ref TEXT,
  $phone TEXT DEFAULT NULL,
  $email TEXT DEFAULT NULL,
  $type TEXT DEFAULT NULL,
  $state TEXT DEFAULT NULL,
  $latitude TEXT DEFAULT NULL,
  $longitude TEXT DEFAULT NULL,
  $societe TEXT DEFAULT NULL,
  $cniCsPassport TEXT DEFAULT NULL,
  $imgCniCsPassport TEXT DEFAULT NULL,
  $zone TEXT DEFAULT NULL,
  $street TEXT DEFAULT NULL,
  $city TEXT DEFAULT NULL,
  $solde REAL DEFAULT NULL,
  $company INTEGER,
  $partnerToken TEXT DEFAULT NULL,
  $customerRank INTEGER DEFAULT 0,
  $supplierRank INTEGER DEFAULT 0,
  $companyType  TEXT DEFAULT NULL
);
''';

  static Future<void> ensureNewColumns(Database db) async {
    final cols = await db.rawQuery("PRAGMA table_info($table)");
    final existing = {for (final r in cols) (r['name'] as String).toLowerCase()};

    Future<void> addIfMissing(String colSql, String colNameLower) async {
      if (!existing.contains(colNameLower)) {
        try {
          await db.execute('ALTER TABLE $table ADD COLUMN $colSql;');
        } catch (_) {}
      }
    }

    // Identité & sync
    await addIfMissing('partner_token TEXT DEFAULT NULL', 'partner_token');

    // Métier Odoo
    await addIfMissing('customer_rank INTEGER DEFAULT 0', 'customer_rank');
    await addIfMissing('supplier_rank INTEGER DEFAULT 0', 'supplier_rank');
    await addIfMissing('company_type TEXT DEFAULT NULL', 'company_type');

    // ✅ AFFECTATION UTILISATEUR (COMMERCIAL / PROMOTRICE)
    await addIfMissing('user_id INTEGER DEFAULT NULL', 'user_id');
  }


  static Future<void> backfillDefaults(Database db) async {
    await db.execute('UPDATE $table SET $customerRank = 0 WHERE $customerRank IS NULL;');
    await db.execute('UPDATE $table SET $supplierRank = 0 WHERE $supplierRank IS NULL;');
    await db.execute('UPDATE $table SET $companyType = LOWER($companyType) WHERE $companyType IS NOT NULL;');
    await db.execute("UPDATE $table SET $companyType = NULL WHERE $companyType NOT IN ('person','company');");
  }

  static Future<bool> _hasColumn(Database db, String tableName, String col) async {
    final info = await db.rawQuery('PRAGMA table_info($tableName)');
    for (final row in info) {
      final name = row['name']?.toString();
      if (name != null && name.toLowerCase() == col.toLowerCase()) return true;
    }
    return false;
  }

  static Future<void> ensureIndexes(Database db) async {
    // ✅ surtout pas UNIQUE ici, car tu as beaucoup de NULL au début
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${table}_token ON $table($partnerToken);',
    );

    await db.execute('CREATE INDEX IF NOT EXISTS idx_${table}_cust ON $table($customerRank);');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_${table}_supp ON $table($supplierRank);');

    final hasCompanyType = await _hasColumn(db, table, companyType);
    if (hasCompanyType) {
      await db.execute('CREATE INDEX IF NOT EXISTS idx_${table}_ctype ON $table($companyType);');
    }

    await db.execute('CREATE INDEX IF NOT EXISTS idx_${table}_nom ON $table($nom);');
  }
}
