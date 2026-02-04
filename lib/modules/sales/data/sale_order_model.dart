// lib/modules/sales/data/sale_order_model.dart
import 'package:meta/meta.dart';

@immutable
class SaleOrder {
  final int? id;
  final String name;
  final String date;
  final int partner;
  final int company;
  final int project;
  final int user;
  final int isSynchronized;
  final double amountTotal;
  final String? saleorderToken;
  final String state;
  final String stateOnServer;
  final String? latitude;
  final String? longitude;
  final double avance;
  final double reste;
  final String typeSale; // "sale"
  final int? place;
  final String? pricelistToken;
  final String? zone;

  const SaleOrder({
    this.id,
    required this.name,
    required this.date,
    required this.partner,
    required this.company,
    required this.project,
    required this.user,
    required this.isSynchronized,
    required this.amountTotal,
    this.saleorderToken,
    required this.state,
    required this.stateOnServer,
    this.latitude,
    this.longitude,
    required this.avance,
    required this.reste,
    required this.typeSale,
    this.place,
    this.pricelistToken,
    this.zone,
  });

  SaleOrder copyWith({
    int? id,
    String? name,
    String? date,
    int? partner,
    int? company,
    int? project,
    int? user,
    int? isSynchronized,
    double? amountTotal,
    String? saleorderToken,
    String? state,
    String? stateOnServer,
    String? latitude,
    String? longitude,
    double? avance,
    double? reste,
    String? typeSale,
    int? place,
    String? zone,
    String? pricelistToken,
  }) {
    return SaleOrder(
      id: id ?? this.id,
      name: name ?? this.name,
      date: date ?? this.date,
      partner: partner ?? this.partner,
      company: company ?? this.company,
      project: project ?? this.project,
      user: user ?? this.user,
      isSynchronized: isSynchronized ?? this.isSynchronized,
      amountTotal: amountTotal ?? this.amountTotal,
      saleorderToken: saleorderToken ?? this.saleorderToken,
      state: state ?? this.state,
      stateOnServer: stateOnServer ?? this.stateOnServer,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      avance: avance ?? this.avance,
      reste: reste ?? this.reste,
      typeSale: typeSale ?? this.typeSale,
      place: place ?? this.place,
      zone: zone ?? this.zone,
      pricelistToken: pricelistToken ?? this.pricelistToken,
    );
  }

  static const tableName = 'SALEORDER';

  static const tableColumns = [
    'id',
    'name',
    'date',
    'partner',
    'company',
    'project',
    'user',
    'amount_total',
    'is_synchronized',
    'state',
    'state_on_server',
    'saleorder_token',
    'latitude',
    'longitude',
    'avance',
    'reste',
    'type_sale',
    'place',
    'pricelist_token',
    'zone',
  ];

  factory SaleOrder.fromMap(Map<String, Object?> map) {
    return SaleOrder(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      date: map['date'] as String? ?? '',
      partner: map['partner'] as int? ?? 0,
      company: map['company'] as int? ?? 0,
      project: map['project'] as int? ?? 0,
      user: map['user'] as int? ?? 0,
      amountTotal: (map['amount_total'] as num?)?.toDouble() ?? 0.0,
      isSynchronized: map['is_synchronized'] as int? ?? 0,
      state: map['state'] as String? ?? 'non syn',
      stateOnServer: map['state_on_server'] as String? ?? 'en attente',
      saleorderToken: map['saleorder_token'] as String?,
      latitude: map['latitude'] as String?,
      longitude: map['longitude'] as String?,
      avance: (map['avance'] as num?)?.toDouble() ?? 0.0,
      reste: (map['reste'] as num?)?.toDouble() ?? 0.0,
      typeSale: map['type_sale'] as String? ?? 'sale',
      place: map['place'] as int?,
      pricelistToken: map['pricelist_token'] as String?,
      zone: map['zone'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'date': date,
      'partner': partner,
      'company': company,
      'project': project,
      'user': user,
      'amount_total': amountTotal,
      'is_synchronized': isSynchronized,
      'state': state,
      'state_on_server': stateOnServer,
      'saleorder_token': saleorderToken,
      'latitude': latitude,
      'longitude': longitude,
      'avance': avance,
      'reste': reste,
      'type_sale': typeSale,
      'place': place,
      'pricelist_token': pricelistToken,
      'zone': zone,
    };
  }

  // Création table (appelée depuis AppDb)
  static const createTableSql = '''
CREATE TABLE IF NOT EXISTS $tableName (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT,
  date TEXT,
  amount_total REAL,
  avance REAL,
  reste REAL,
  partner INTEGER,
  company INTEGER,
  project INTEGER,
  user INTEGER,
  is_synchronized INTEGER,
  state TEXT,
  longitude TEXT,
  latitude TEXT,
  state_on_server TEXT,
  type_sale TEXT DEFAULT 'sale',
  zone TEXT,
  place INTEGER,
  pricelist_token TEXT,
  saleorder_token TEXT
);
''';
}
