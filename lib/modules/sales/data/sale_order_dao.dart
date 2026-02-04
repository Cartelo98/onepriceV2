import 'package:sqflite/sqflite.dart';
import '../../../core/db/app_db.dart';
import 'sale_order_model.dart';
import 'sale_order_line_model.dart';

class SaleOrderDao {
  Future<Database> get _db async => AppDb.instance;

  Future<Database> getDatabase() async {
    return await _db;
  }

  // ---- SALEORDER ----

  Future<int> getMaxId() async {
    final db = await _db;
    final res = await db.rawQuery(
      'SELECT MAX(id) as max_id FROM ${SaleOrder.tableName}',
    );
    final value = res.first['max_id'];
    if (value == null) return 0;
    return (value as int);
  }

  Future<SaleOrder?> getById(int id) async {
    final db = await _db;
    final res = await db.query(
      SaleOrder.tableName,
      columns: SaleOrder.tableColumns,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (res.isEmpty) return null;
    return SaleOrder.fromMap(res.first);
  }

  Future<SaleOrder?> getByName(String name) async {
    final db = await _db;
    final res = await db.query(
      SaleOrder.tableName,
      columns: SaleOrder.tableColumns,
      where: 'name = ?',
      whereArgs: [name],
    );
    if (res.isEmpty) return null;
    return SaleOrder.fromMap(res.first);
  }

  Future<SaleOrder?> getByToken(String token) async {
    final db = await _db;
    final res = await db.query(
      SaleOrder.tableName,
      columns: SaleOrder.tableColumns,
      where: 'saleorder_token = ?',
      whereArgs: [token],
    );
    if (res.isEmpty) return null;
    return SaleOrder.fromMap(res.first);
  }

  Future<SaleOrder> insert(SaleOrder sale) async {
    final db = await _db;
    final id = await db.insert(SaleOrder.tableName, sale.toMap());
    return sale.copyWith(id: id);
  }

  Future<int> update(SaleOrder sale) async {
    final db = await _db;
    return db.update(
      SaleOrder.tableName,
      sale.toMap(),
      where: 'id = ?',
      whereArgs: [sale.id],
    );
  }

  Future<void> delete(SaleOrder sale) async {
    final db = await _db;

    // supprimer les lignes
    await db.delete(
      SaleOrderLine.tableName,
      where: 'saleorder = ?',
      whereArgs: [sale.id],
    );

    // supprimer la vente
    await db.delete(
      SaleOrder.tableName,
      where: 'id = ?',
      whereArgs: [sale.id],
    );
  }

  /// ⚠️ MÉTHODE GÉNÉRIQUE (inchangée)
  Future<List<SaleOrder>> getAll({
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await _db;
    final res = await db.query(
      SaleOrder.tableName,
      columns: SaleOrder.tableColumns,
      where: where,
      whereArgs: whereArgs,
      orderBy: 'id DESC',
    );
    return res.map((e) => SaleOrder.fromMap(e)).toList();
  }

  /// ✅ NOUVELLE MÉTHODE : ventes visibles selon l’utilisateur
  /// - admin : toutes les ventes
  /// - autre : uniquement ses ventes
  Future<List<SaleOrder>> getForUser({
    required int userId,
    required bool isAdmin,
  }) async {
    final db = await _db;

    if (isAdmin) {
      final res = await db.query(
        SaleOrder.tableName,
        columns: SaleOrder.tableColumns,
        orderBy: 'id DESC',
      );
      return res.map((e) => SaleOrder.fromMap(e)).toList();
    }

    final res = await db.query(
      SaleOrder.tableName,
      columns: SaleOrder.tableColumns,
      where: 'user = ?',
      whereArgs: [userId],
      orderBy: 'id DESC',
    );

    return res.map((e) => SaleOrder.fromMap(e)).toList();
  }

  // ---- SALEORDERLINE ----

  Future<SaleOrderLine?> getLineById(int id) async {
    final db = await _db;
    final res = await db.query(
      SaleOrderLine.tableName,
      columns: SaleOrderLine.tableColumns,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return SaleOrderLine.fromMap(res.first);
  }

  Future<List<SaleOrderLine>> getLinesBySaleId(int saleId) async {
    final db = await _db;
    final res = await db.query(
      SaleOrderLine.tableName,
      columns: SaleOrderLine.tableColumns,
      where: 'saleorder = ?',
      whereArgs: [saleId],
      orderBy: 'id DESC',
    );
    return res.map((e) => SaleOrderLine.fromMap(e)).toList();
  }

  Future<List<SaleOrderLine>> getLinesForSale(SaleOrder sale) async {
    final db = await _db;
    final res = await db.query(
      SaleOrderLine.tableName,
      columns: SaleOrderLine.tableColumns,
      where: 'saleorder = ?',
      whereArgs: [sale.id],
    );
    return res.map((e) => SaleOrderLine.fromMap(e)).toList();
  }

  Future<SaleOrderLine> insertLine(SaleOrderLine line) async {
    final db = await _db;
    final id = await db.insert(
      SaleOrderLine.tableName,
      line.toMap(),
    );
    return line.copyWith(id: id);
  }

  Future<int> updateLine(SaleOrderLine line) async {
    final db = await _db;
    return db.update(
      SaleOrderLine.tableName,
      line.toMap(),
      where: 'id = ?',
      whereArgs: [line.id],
    );
  }

  Future<void> deleteLine(SaleOrderLine line) async {
    final db = await _db;
    await db.delete(
      SaleOrderLine.tableName,
      where: 'id = ?',
      whereArgs: [line.id],
    );
  }

  // ---- PAIEMENTS ----

  Future<double> getPaymentAmountForSale(int saleOrderId) async {
    final db = await _db;
    final res = await db.rawQuery(
      'SELECT SUM(amount_total) as total FROM PAIEMENT WHERE saleorder = ?',
      [saleOrderId],
    );
    final value = res.first['total'];
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    return 0.0;
  }

  Future<List<Map<String, Object?>>> getPaymentsForSaleRaw(int saleOrderId) async {
    final db = await _db;
    return db.query(
      'PAIEMENT',
      where: 'saleorder = ?',
      whereArgs: [saleOrderId],
    );
  }

  // ---- STATS PRODUITS ----

  Future<List<ProductSalesStat>> getProductSalesStats() async {
    final db = await _db;

    final res = await db.rawQuery('''
      SELECT 
        p.id AS product_id,
        p.name AS product_name,
        p.code AS product_code,
        IFNULL(SUM(l.quantity), 0) AS qty_sold,
        IFNULL(SUM(l.subtotal), 0) AS revenue
      FROM PRODUCT p
      LEFT JOIN ${SaleOrderLine.tableName} l
        ON p.id = l.product
      GROUP BY p.id, p.name, p.code
      ORDER BY revenue DESC
    ''');

    return res.map((row) => ProductSalesStat.fromMap(row)).toList();
  }

  Future<List<int>> getDistinctProductIdsForSales(List<int> saleIds) async {
    if (saleIds.isEmpty) return [];

    final db = await _db;
    final placeholders = List.filled(saleIds.length, '?').join(',');

    final res = await db.rawQuery(
      '''
    SELECT DISTINCT product
    FROM SALEORDERLINE
    WHERE saleorder IN ($placeholders)
      AND product IS NOT NULL
    ''',
      saleIds,
    );

    return res.map((e) => e['product'] as int).toList();
  }


  Future<List<int>> getDistinctProductIds() async {
    final db = await _db;
    final res = await db.rawQuery(
      'SELECT DISTINCT product FROM SALEORDERLINE WHERE product IS NOT NULL',
    );
    return res.map((e) => e['product'] as int).toList();
  }
}

/// DTO stats produit (inchangé)
class ProductSalesStat {
  final int productId;
  final String name;
  final String code;
  final double qtySold;
  final double revenue;

  bool get isSold => qtySold > 0;

  ProductSalesStat({
    required this.productId,
    required this.name,
    required this.code,
    required this.qtySold,
    required this.revenue,
  });

  factory ProductSalesStat.fromMap(Map<String, Object?> map) {
    return ProductSalesStat(
      productId: map['product_id'] as int,
      name: map['product_name'] as String? ?? '',
      code: map['product_code'] as String? ?? '',
      qtySold: (map['qty_sold'] as num?)?.toDouble() ?? 0.0,
      revenue: (map['revenue'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
