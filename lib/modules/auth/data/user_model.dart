/// Modèle User (aligné sur RESUSER sans `role` ni `user_token`)
class User {
  /// Identifiant Odoo (stocké en base dans la colonne `odoo_id`)
  final int id;
  final String name;
  final String login;
  final String? email;
  final int? companyId;
  /// Mappé sur `is_connect` : "connectable" / "non_connectable"
  final bool isConnected;
  /// Mappé sur `date_last_connect`
  final String? lastLoginIso;

  const User({
    required this.id,
    required this.name,
    required this.login,
    this.email,
    this.companyId,
    this.isConnected = false,
    this.lastLoginIso,
  });

  /// Modèle -> ligne RESUSER
  Map<String, Object?> toRow() => {
    'odoo_id': id,
    'name': name,
    'login': login,
    'email': email,
    'company': companyId,
    'is_connect': isConnected ? 'connectable' : 'non_connectable',
    'date_last_connect': lastLoginIso,
  };

  /// Ligne RESUSER -> modèle
  factory User.fromRow(Map<String, Object?> r) => User(
    // priorité à odoo_id; fallback sur id local si la migration n'est pas encore passée
    id: (r['odoo_id'] as num?)?.toInt() ?? (r['id'] as num?)?.toInt() ?? 0,
    name: (r['name'] as String?) ?? '',
    login: (r['login'] as String?) ?? '',
    email: r['email'] as String?,
    companyId: (r['company'] as num?)?.toInt(),
    isConnected: ((r['is_connect'] as String?) ?? '').toLowerCase() == 'connectable',
    lastLoginIso: r['date_last_connect'] as String?,
  );
}
