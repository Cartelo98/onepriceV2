// lib/modules/sales/data/sale_order_line_model.dart
import 'package:meta/meta.dart';

@immutable
class SaleOrderLine {
  final int? id;
  final int product;
  final double quantity;
  final double pu;
  final String uom;
  final double subtotal;
  final int project;
  final int isSynchronized;
  final int saleorder;

  const SaleOrderLine({
    this.id,
    required this.product,
    required this.quantity,
    required this.pu,
    required this.uom,
    required this.subtotal,
    required this.project,
    required this.isSynchronized,
    required this.saleorder,
  });

  static const tableName = 'SALEORDERLINE';

  static const tableColumns = [
    'id',
    'product',
    'quantity',
    'pu',
    'uom',
    'subtotal',
    'project',
    'is_synchronized',
    'saleorder',
  ];

  factory SaleOrderLine.fromMap(Map<String, Object?> map) {
    return SaleOrderLine(
      id: map['id'] as int?,
      product: map['product'] as int? ?? 0,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      pu: (map['pu'] as num?)?.toDouble() ?? 0.0,
      uom: map['uom'] as String? ?? '',
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      project: map['project'] as int? ?? 0,
      isSynchronized: map['is_synchronized'] as int? ?? 0,
      saleorder: map['saleorder'] as int? ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'product': product,
      'quantity': quantity,
      'pu': pu,
      'uom': uom,
      'subtotal': subtotal,
      'project': project,
      'is_synchronized': isSynchronized,
      'saleorder': saleorder,
    };
  }

  static const createTableSql = '''
CREATE TABLE IF NOT EXISTS $tableName (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product INTEGER,
  quantity REAL,
  pu REAL,
  uom TEXT,
  subtotal REAL,
  project INTEGER,
  is_synchronized INTEGER,
  saleorder INTEGER
);
''';

  /// 🔹 Méthode attendue par ton controller : copyWith
  SaleOrderLine copyWith({
    int? id,
    int? product,
    double? quantity,
    double? pu,
    String? uom,
    double? subtotal,
    int? project,
    int? isSynchronized,
    int? saleorder,
  }) {
    return SaleOrderLine(
      id: id ?? this.id,
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      pu: pu ?? this.pu,
      uom: uom ?? this.uom,
      subtotal: subtotal ?? this.subtotal,
      project: project ?? this.project,
      isSynchronized: isSynchronized ?? this.isSynchronized,
      saleorder: saleorder ?? this.saleorder,
    );
  }
}
