// lib/modules/products/data/product_model.dart
class Product {
  final int? id;                 // id local (autoincr)
  final int? company;            // company_id (int)

  final String productName;      // product_name
  final String productCode;      // product_code

  final num? productPriceUnit;   // product_price_unit
  final num? productQty;         // product_qty
  final num? productCost;        // product_cost

  final String? productToken;    // product_token (id serveur, code unique, etc.)

  Product({
    this.id,
    this.company,
    required this.productName,
    required this.productCode,
    this.productPriceUnit,
    this.productQty,
    this.productCost,
    this.productToken,
  });

  factory Product.fromMap(Map<String, dynamic> m) {
    int? _toInt(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      if (v is double) return v.round();
      return int.tryParse(v.toString());
    }

    num? _toNum(dynamic v) {
      if (v == null) return null;
      if (v is num) return v;
      final s = v.toString().trim();
      if (s.isEmpty) return null;
      return num.tryParse(s.replaceAll(',', '.'));
    }

    String _toStr(dynamic v) => (v ?? '').toString();

    // Accepte alias Odoo: name, default_code, list_price, qty_available, standard_price, token/id
    return Product(
      id: _toInt(m['id']), // quand on lit depuis la DB locale
      company: _toInt(m['company'] ?? m['company_id']),

      productName: _toStr(m['product_name'] ?? m['name']),
      productCode: _toStr(m['product_code'] ?? m['default_code']),

      productPriceUnit: _toNum(m['product_price_unit'] ?? m['price_unit'] ?? m['list_price']),
      productQty: _toNum(m['product_qty'] ?? m['qty'] ?? m['qty_available']),
      productCost: _toNum(m['product_cost'] ?? m['cost'] ?? m['standard_price']),

      productToken: (m['product_token'] ?? m['token'] ?? m['barcode'] ?? m['id'])?.toString(),
    );
  }

  Map<String, dynamic> toDb() => {
    'company': company,
    'product_name': productName,
    'product_code': productCode,
    'product_price_unit': productPriceUnit,
    'product_qty': productQty,
    'product_cost': productCost,
    'product_token': productToken,
  };

  Product copyWith({
    int? id,
    int? company,
    String? productName,
    String? productCode,
    num? productPriceUnit,
    num? productQty,
    num? productCost,
    String? productToken,
  }) {
    return Product(
      id: id ?? this.id,
      company: company ?? this.company,
      productName: productName ?? this.productName,
      productCode: productCode ?? this.productCode,
      productPriceUnit: productPriceUnit ?? this.productPriceUnit,
      productQty: productQty ?? this.productQty,
      productCost: productCost ?? this.productCost,
      productToken: productToken ?? this.productToken,
    );
  }
}
