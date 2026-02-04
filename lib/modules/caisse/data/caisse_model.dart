// data/caisse_model.dart
class Journal {
  final int? id;
  final String? name;   // API: journal_name / name
  final String? token;  // API: journal_token / token

  const Journal({
    required this.id,
    required this.name,
    required this.token,
  });

  static String? _str(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static int? _int(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString().trim());
  }

  static T? _first<T>(Map m, List<String> keys) {
    for (final k in keys) {
      if (m.containsKey(k) && m[k] != null) {
        final v = m[k];
        if (v is T) return v;
        return m[k] as T?;
      }
    }
    return null;
  }

  factory Journal.fromJsonAPI(Map<String, dynamic> json) {
    return Journal(
      id: _int(_first(json, const ['id'])),
      name: _str(_first(json, const ['journal_name', 'name'])),
      token: _str(_first(json, const ['journal_token', 'token'])),
    );
  }

  factory Journal.fromJsonDB(Map<String, Object?> m) {
    return Journal(
      id: _int(m[JournalTable.id]),
      name: _str(m[JournalTable.name]),
      token: _str(m[JournalTable.token]),
    );
  }

  Map<String, Object?> toMap() => {
    JournalTable.id: id,
    JournalTable.name: name,
    JournalTable.token: token,
  };

  Map<String, dynamic> toJsonAPI() => {
    'id': id,
    'journal_name': name,
    'journal_token': token,
  };

  Journal copyWith({int? id, String? name, String? token}) => Journal(
    id: id ?? this.id,
    name: name ?? this.name,
    token: token ?? this.token,
  );
}

class JournalTable {
  static const table = 'CAISSE';
  static const id = 'id';
  static const name = 'name';
  static const token = 'journal_token';

  static const columns = <String>[id, name, token];

  // ➜ token unique pour éviter les doublons
  static const createTable = '''
CREATE TABLE IF NOT EXISTS $table (
  $id INTEGER PRIMARY KEY AUTOINCREMENT,
  $name TEXT,
  $token TEXT NOT NULL UNIQUE
);
''';
}
