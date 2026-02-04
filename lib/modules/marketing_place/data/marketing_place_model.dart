import 'package:sqflite/sqflite.dart';

class MarketingPlace {
  int? id;
  String? name;
  String? placeToken;

  // Nom de la table et colonnes
  static const String tableName = "MARKETINGPLACE";
  static const String columnId = "id";
  static const String columnName = "name";
  static const String columnPlaceToken = "place_token";

  MarketingPlace({this.id, this.name, this.placeToken});

  // Convertir un Map (DB) en objet
  factory MarketingPlace.fromMap(Map<String, dynamic> map) {
    return MarketingPlace(
      id: map[columnId] as int?,
      name: map[columnName] as String?,
      placeToken: map[columnPlaceToken] as String?,
    );
  }

  // Convertir objet en Map (DB)
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      columnName: name,
      columnPlaceToken: placeToken,
    };
    if (id != null) {
      map[columnId] = id;
    }
    return map;
  }

  // Création de la table
  static Future<void> createTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnName TEXT DEFAULT NULL,
        $columnPlaceToken TEXT DEFAULT NULL
      )
    ''');
  }

  // Suppression de la table
  static Future<void> dropTable(Database db) async {
    await db.execute('DROP TABLE IF EXISTS $tableName');
  }
}
