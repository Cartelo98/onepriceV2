class ProjectTable {
  static const table = 'PROJECT';

  // Colonnes EXACTEMENT comme dans la base legacy
  static const id = 'id';
  static const projectName = 'project_name';
  static const projectCode = 'project_code';
  static const projectPartner = 'project_partner';
  static const company = 'company';
  static const projectObject = 'project_object';
  static const projectDescription = 'project_description';
  static const serverToken = 'server_token';
  static const projectToken = 'project_token';

  static const columns = <String>[
    id, projectName, projectCode, projectPartner, company,
    projectObject, projectDescription, serverToken, projectToken,
  ];

  /// Schéma corrigé (orthographe integer, bons noms)
  static const createTableSql = '''
CREATE TABLE IF NOT EXISTS $table (
  $id INTEGER PRIMARY KEY AUTOINCREMENT,
  $projectCode TEXT,
  $projectName TEXT,
  $projectPartner INTEGER,
  $company INTEGER,
  $projectObject TEXT,
  $projectDescription TEXT,
  $serverToken TEXT,
  $projectToken TEXT
)
''';
}

class Project {
  final int? id;
  final String? projectName;
  final String? projectCode;
  final int? projectPartner;
  final int? company;
  final String? projectObject;
  final String? projectDescription;
  final String? projectToken;
  final String? serverToken;

  Project({
    this.id,
    this.projectName,
    this.projectCode,
    this.projectPartner,
    this.company,
    this.projectObject,
    this.projectDescription,
    this.projectToken,
    this.serverToken,
  });

  factory Project.fromJsonDB(Map<String, Object?> m) => Project(
    id: m[ProjectTable.id] as int?,
    projectName: m[ProjectTable.projectName]?.toString(),
    projectCode: m[ProjectTable.projectCode]?.toString(),
    projectPartner: _toInt(m[ProjectTable.projectPartner]),
    company: _toInt(m[ProjectTable.company]),
    projectObject: m[ProjectTable.projectObject]?.toString(),
    projectDescription: m[ProjectTable.projectDescription]?.toString(),
    serverToken: m[ProjectTable.serverToken]?.toString(),
    projectToken: m[ProjectTable.projectToken]?.toString(),
  );

  Map<String, Object?> toMap() => {
    ProjectTable.id: id,
    ProjectTable.projectName: projectName,
    ProjectTable.projectCode: projectCode,
    ProjectTable.projectPartner: projectPartner,
    ProjectTable.company: company,
    ProjectTable.projectObject: projectObject,
    ProjectTable.projectDescription: projectDescription,
    ProjectTable.serverToken: serverToken,
    ProjectTable.projectToken: projectToken,
  };

  Project copyWith({
    int? id,
    String? projectName,
    String? projectCode,
    int? projectPartner,
    int? company,
    String? projectObject,
    String? projectDescription,
    String? projectToken,
    String? serverToken,
  }) => Project(
    id: id ?? this.id,
    projectName: projectName ?? this.projectName,
    projectCode: projectCode ?? this.projectCode,
    projectPartner: projectPartner ?? this.projectPartner,
    company: company ?? this.company,
    projectObject: projectObject ?? this.projectObject,
    projectDescription: projectDescription ?? this.projectDescription,
    projectToken: projectToken ?? this.projectToken,
    serverToken: serverToken ?? this.serverToken,
  );
}

int? _toInt(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  return int.tryParse('$v');
}
