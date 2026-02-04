import 'package:sqflite/sqflite.dart';

class PaiementTable {
  static const String table = 'PAIEMENT'; // casse pas importante pour SQLite

  // Colonnes (exactement comme en Java)
  static const String id             = 'id';
  static const String name           = 'name';
  static const String date           = 'date';
  static const String amountTotal    = 'amount_total';
  static const String partner        = 'partner';
  static const String company        = 'company';
  static const String caisse         = 'caisse';
  static const String user           = 'user';
  static const String purchase       = 'purchase';
  static const String saleorder      = 'saleorder';
  static const String isSynchronized = 'is_synchronized';
  static const String state          = 'state';
  static const String longitude      = 'longitude';
  static const String latitude       = 'latitude';
  static const String type           = 'type';
  static const String nature         = 'nature';
  static const String stateOnServer  = 'state_on_server';
  static const String paiementToken  = 'paiement_token';
  static const String saleOrderToken = 'saleorder_token';


  static const List<String> columns = [
    id,
    name,
    date,
    amountTotal,
    partner,
    company,
    caisse,
    user,
    purchase,
    saleorder,
    saleOrderToken,
    isSynchronized,
    state,
    longitude,
    latitude,
    type,
    nature,
    stateOnServer,
    paiementToken,
  ];

  /// CREATE TABLE comme dans Android
  /// (en Java c’est `integer` pour amount_total ; on garde pareil pour être 100% compatible).
  static const String createTable = '''
  CREATE TABLE IF NOT EXISTS PAIEMENT (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT DEFAULT NULL,
    date TEXT DEFAULT NULL,
    amount_total INTEGER DEFAULT NULL,
    partner INTEGER,
    company INTEGER,
    caisse INTEGER,
    user INTEGER DEFAULT NULL,
    purchase INTEGER DEFAULT NULL,
    saleorder INTEGER DEFAULT NULL,
    saleorder_token TEXT DEFAULT NULL,
    is_synchronized INTEGER DEFAULT NULL,
    state TEXT DEFAULT NULL,
    longitude TEXT DEFAULT NULL,
    latitude TEXT DEFAULT NULL,
    type TEXT DEFAULT NULL,
    nature TEXT DEFAULT 'sale',
    state_on_server TEXT DEFAULT NULL,
    paiement_token TEXT DEFAULT NULL
  );
  ''';

  /// Équivalent de `upgrade` côté Java:
  /// on ajoute `caisse` et `nature` si absents.
  static Future<void> ensureNewColumns(Database db) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    bool hasColumn(String col) =>
        info.any((c) => (c['name'] as String) == col);

    Future<void> addIfMissing(String col, String type, String defaultClause) async {
      if (!hasColumn(col)) {
        await db.execute(
          'ALTER TABLE $table ADD COLUMN $col $type $defaultClause;',
        );
      }
    }

    await addIfMissing(caisse, 'INTEGER', 'DEFAULT NULL');
    await addIfMissing(nature, 'TEXT', "DEFAULT 'sale'");
    await addIfMissing(saleOrderToken, 'TEXT', 'DEFAULT NULL');
  }
}

class Paiement {
  int? id;
  String name;
  String date;
  int partner;
  int company;
  int user;
  int isSynchronized;
  double amountTotal;
  String? paiementToken;
  String state;
  String stateOnServer;
  String? latitude;
  String? longitude;
  String type;
  String nature;
  int? saleorder;
  String? saleOrderToken;
  int? purchase;
  int? caisse;

  Paiement({
    this.id,
    required this.name,
    required this.date,
    required this.partner,
    required this.company,
    required this.user,
    required this.isSynchronized,
    required this.amountTotal,
    this.paiementToken,
    required this.state,
    required this.stateOnServer,
    this.latitude,
    this.longitude,
    required this.type,
    required this.nature,
    this.saleorder,
    this.saleOrderToken, // ✅
    this.purchase,
    this.caisse,
  });


  Map<String, dynamic> toMap() {
    return {
      PaiementTable.id            : id,
      PaiementTable.name          : name,
      PaiementTable.date          : date,
      PaiementTable.partner       : partner,
      PaiementTable.company       : company,
      PaiementTable.user          : user,
      PaiementTable.isSynchronized: isSynchronized,
      PaiementTable.amountTotal   : amountTotal,
      PaiementTable.paiementToken : paiementToken,
      PaiementTable.state         : state,
      PaiementTable.stateOnServer : stateOnServer,
      PaiementTable.latitude      : latitude,
      PaiementTable.longitude     : longitude,
      PaiementTable.type          : type,
      PaiementTable.nature        : nature,
      PaiementTable.saleorder     : saleorder,
      PaiementTable.saleOrderToken : saleOrderToken,
      PaiementTable.purchase      : purchase,
      PaiementTable.caisse        : caisse,
    };
  }

  factory Paiement.fromJsonDB(Map<String, dynamic> map) {
    double _toDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    int _toInt(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString()) ?? 0;
    }

    int? _toIntOrNull(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString());
    }

    return Paiement(
      id            : _toInt(map[PaiementTable.id]),
      name          : (map[PaiementTable.name] ?? '').toString(),
      date          : (map[PaiementTable.date] ?? '').toString(),
      partner       : _toInt(map[PaiementTable.partner]),
      company       : _toInt(map[PaiementTable.company]),
      user          : _toInt(map[PaiementTable.user]),
      isSynchronized: _toInt(map[PaiementTable.isSynchronized]),
      amountTotal   : _toDouble(map[PaiementTable.amountTotal]),
      paiementToken : map[PaiementTable.paiementToken]?.toString(),
      state         : (map[PaiementTable.state] ?? '').toString(),
      stateOnServer : (map[PaiementTable.stateOnServer] ?? '').toString(),
      latitude      : map[PaiementTable.latitude]?.toString(),
      longitude     : map[PaiementTable.longitude]?.toString(),
      type          : (map[PaiementTable.type] ?? '').toString(),
      nature        : (map[PaiementTable.nature] ?? 'sale').toString(),
      saleorder     : _toIntOrNull(map[PaiementTable.saleorder]),
      saleOrderToken : map[PaiementTable.saleOrderToken]?.toString(),
      purchase      : _toIntOrNull(map[PaiementTable.purchase]),
      caisse        : _toIntOrNull(map[PaiementTable.caisse]),
    );
  }
}
