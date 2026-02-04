class StockConsumed {
  int? id;
  int product;
  double qtyInit;
  double qtyDeliver;
  double qtyConsumed;
  double qtyRest;
  int company;
  int project;
  int? activity;
  int user;
  String? dateConsumed;
  int isSynchronized;
  String? state;
  String? stockToken;

  StockConsumed({
    this.id,
    required this.product,
    required this.qtyInit,
    required this.qtyDeliver,
    required this.qtyConsumed,
    required this.qtyRest,
    required this.company,
    required this.project,
    this.activity,
    required this.user,
    this.dateConsumed,
    this.isSynchronized = 0,
    this.state,
    this.stockToken,
  });

  /// ---- DB mapping ----
  factory StockConsumed.fromDb(Map<String, dynamic> map) {
    return StockConsumed(
      id: map['id'] as int?,
      product: map['product'],
      qtyInit: (map['qty_init'] as num).toDouble(),
      qtyDeliver: (map['qty_deliver'] as num).toDouble(),
      qtyConsumed: (map['qty_consumed'] as num).toDouble(),
      qtyRest: (map['qty_rest'] as num).toDouble(),
      company: map['company'],
      project: map['project'],
      activity: map['activity'],
      user: map['user'],
      dateConsumed: map['date_consumed'],
      isSynchronized: map['is_synchronized'],
      state: map['state'],
      stockToken: map['stock_token'],
    );
  }

  Map<String, dynamic> toDb() {
    return {
      'id': id,
      'product': product,
      'qty_init': qtyInit,
      'qty_deliver': qtyDeliver,
      'qty_consumed': qtyConsumed,
      'qty_rest': qtyRest,
      'company': company,
      'project': project,
      'activity': activity,
      'user': user,
      'date_consumed': dateConsumed,
      'is_synchronized': isSynchronized,
      'state': state,
      'stock_token': stockToken,
    };
  }

  /// ---- SQL ----
  static const table = 'STOCKCONSUMED';

  static const createTable = '''
  CREATE TABLE IF NOT EXISTS STOCKCONSUMED (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    product INTEGER,
    qty_init REAL,
    qty_deliver REAL,
    qty_consumed REAL,
    qty_rest REAL,
    company INTEGER,
    project INTEGER,
    activity INTEGER DEFAULT NULL,
    user INTEGER,
    date_consumed TEXT DEFAULT NULL,
    is_synchronized INTEGER,
    state TEXT DEFAULT NULL,
    stock_token TEXT DEFAULT NULL
  )
  ''';
}
