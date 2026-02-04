// lib/modules/purchase/data/purchase_model.dart
class PurchaseModel {
  final int id;
  final String name;
  final String date;
  final int partner;
  final int company;
  final int project;
  final int user;
  final int isSynchronized;
  final double amountTotal;
  final double logisticsCost;
  final double avance;
  final double reste;
  final String purchaseToken;
  final String state;
  final String stateOnServer;
  final String latitude;
  final String longitude;

  PurchaseModel({
    required this.id,
    required this.name,
    required this.date,
    required this.partner,
    required this.company,
    required this.project,
    required this.user,
    required this.isSynchronized,
    required this.amountTotal,
    required this.logisticsCost,
    required this.avance,
    required this.reste,
    required this.purchaseToken,
    required this.state,
    required this.stateOnServer,
    required this.latitude,
    required this.longitude,
  });

  factory PurchaseModel.fromMap(Map<String, Object?> map) {
    double _toDouble(Object? v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    return PurchaseModel(
      id: (map['id'] as int?) ?? 0,
      name: (map['name'] as String?) ?? '',
      date: (map['date'] as String?) ?? '',
      partner: (map['partner'] as int?) ?? 0,
      company: (map['company'] as int?) ?? 0,
      project: (map['project'] as int?) ?? 0,
      user: (map['user'] as int?) ?? 0,
      isSynchronized: (map['is_synchronized'] as int?) ?? 0,
      amountTotal: _toDouble(map['amount_total']),
      logisticsCost: _toDouble(map['logistics_cost']),
      avance: _toDouble(map['avance']),
      reste: _toDouble(map['reste']),
      purchaseToken: (map['purchase_token'] as String?) ?? '',
      state: (map['state'] as String?) ?? '',
      stateOnServer: (map['state_on_server'] as String?) ?? '',
      latitude: (map['latitude'] as String?) ?? '',
      longitude: (map['longitude'] as String?) ?? '',
    );
  }
}
