class MarketingSaleFollowup {
  int? id;
  String? name;
  String? date;
  String? heure;

  int? product;
  int? company;
  int? user;
  int? place;

  double qty;
  double pu;
  double amountTotal;

  String? marketingsaleToken;
  String? state;
  String? stateOnServer;

  String? latitude;
  String? longitude;

  int isSynchronized; // 0 ou 1

  MarketingSaleFollowup({
    this.id,
    this.name,
    this.date,
    this.heure,
    this.product,
    this.company,
    this.user,
    this.place,
    this.marketingsaleToken,
    this.state,
    this.stateOnServer,
    this.latitude,
    this.longitude,
    this.qty = 0,
    this.pu = 0,
    this.amountTotal = 0,
    this.isSynchronized = 0,
  });

  // ─────────────────────────────────────────────
  // DB → MODEL
  // ─────────────────────────────────────────────
  factory MarketingSaleFollowup.fromMap(Map<String, dynamic> map) {
    return MarketingSaleFollowup(
      id: map['id'],
      name: map['name'],
      date: map['date'],
      heure: map['heure'],
      product: map['product'],
      company: map['company'],
      user: map['user'],
      place: map['place'],
      qty: (map['qty'] ?? 0).toDouble(),
      pu: (map['pu'] ?? 0).toDouble(),
      amountTotal: (map['amount_total'] ?? 0).toDouble(),
      marketingsaleToken: map['marketingsale_token'],
      state: map['state'],
      stateOnServer: map['state_on_server'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      isSynchronized: map['is_synchronized'] ?? 0,
    );
  }

  // ─────────────────────────────────────────────
  // MODEL → DB
  // ─────────────────────────────────────────────
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'date': date,
      'heure': heure,
      'product': product,
      'company': company,
      'user': user,
      'place': place,
      'qty': qty,
      'pu': pu,
      'amount_total': amountTotal,
      'marketingsale_token': marketingsaleToken,
      'state': state,
      'state_on_server': stateOnServer,
      'latitude': latitude,
      'longitude': longitude,
      'is_synchronized': isSynchronized,
    };
  }

  // =========================================================
  // 🔁 SQLITE → OBJECT
  // =========================================================
  factory MarketingSaleFollowup.fromRow(Map<String, dynamic> row) {
    return MarketingSaleFollowup(
      id: row['id'] as int?,
      name: row['name'] as String?,
      date: row['date'] as String?,
      heure: row['heure'] as String?,
      marketingsaleToken: row['marketingsale_token'] as String?,

      product: row['product'] as int?,
      place: row['place'] as int?,

      qty: (row['qty'] as num?)?.toDouble() ?? 0,
      pu: (row['pu'] as num?)?.toDouble() ?? 0,
      amountTotal: (row['amount_total'] as num?)?.toDouble() ?? 0,

      user: row['user'] as int?,
      company: row['company'] as int?,

      longitude: row['longitude'] as String?,
      latitude: row['latitude'] as String?,

      state: row['state'] as String?,
      stateOnServer: row['state_on_server'] as String?,
      isSynchronized: row['is_synchronized'] as int? ?? 0,
    );
  }

  // =========================================================
  // 🔁 OBJECT → SQLITE
  // =========================================================
  Map<String, dynamic> toRow() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'date': date,
      'heure': heure,
      'marketingsale_token': marketingsaleToken,

      'product': product,
      'place': place,

      'qty': qty,
      'pu': pu,
      'amount_total': amountTotal,

      'user': user,
      'company': company,

      'longitude': longitude,
      'latitude': latitude,

      'state': state,
      'state_on_server': stateOnServer,
      'is_synchronized': isSynchronized,
    };
  }

  bool get synchronized => isSynchronized == 1;
}
