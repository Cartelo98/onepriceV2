import 'package:sqflite/sqflite.dart';

class TaskTable {
  static const table = 'TASKS';
  static const id = 'id';
  static const taskName = 'task_name';
  static const company = 'company';
  static const project = 'project';
  static const taskDescription = 'task_description';
  static const taskToken = 'task_token';

  static const columns = <String>[
    id, taskName, project, company, taskDescription, taskToken,
  ];
}

class Task {
  final int? id;
  final String taskName;
  final int? company;
  final int? project;
  final String? taskDescription;
  final String? taskToken;

  const Task({
    this.id,
    required this.taskName,
    this.company,
    this.project,
    this.taskDescription,
    this.taskToken,
  });

  Task copyWith({
    int? id,
    String? taskName,
    int? company,
    int? project,
    String? taskDescription,
    String? taskToken,
  }) {
    return Task(
      id: id ?? this.id,
      taskName: taskName ?? this.taskName,
      company: company ?? this.company,
      project: project ?? this.project,
      taskDescription: taskDescription ?? this.taskDescription,
      taskToken: taskToken ?? this.taskToken,
    );
  }

  // --------- API → Model ----------
  factory Task.fromJsonAPI(Map<String, dynamic> m) {
    return Task(
      id: (m['id'] is num) ? (m['id'] as num).toInt() : int.tryParse('${m['id']}'),
      taskName: (m['task_name'] ?? m['name'] ?? '').toString().trim(),
      company: (m['company'] is num) ? (m['company'] as num).toInt() : int.tryParse('${m['company']}'),
      project: (m['project'] is num) ? (m['project'] as num).toInt() : int.tryParse('${m['project']}'),
      taskDescription: m['task_description']?.toString(),
      taskToken: (m['task_token'] ?? m['token'])?.toString(),
    );
  }

  // --------- DB → Model ----------
  factory Task.fromJsonDB(Map<String, Object?> m) {
    return Task(
      id: m[TaskTable.id] as int?,
      taskName: (m[TaskTable.taskName] ?? '').toString(),
      company: (m[TaskTable.company] is int)
          ? m[TaskTable.company] as int
          : int.tryParse('${m[TaskTable.company]}'),
      project: (m[TaskTable.project] is int)
          ? m[TaskTable.project] as int
          : int.tryParse('${m[TaskTable.project]}'),
      taskDescription: m[TaskTable.taskDescription]?.toString(),
      taskToken: m[TaskTable.taskToken]?.toString(),
    );
  }

  // --------- Model → DB ----------
  Map<String, Object?> toMap() {
    return {
      TaskTable.id: id,
      TaskTable.taskName: taskName,
      TaskTable.company: company,
      TaskTable.project: project,
      TaskTable.taskDescription: taskDescription,
      TaskTable.taskToken: taskToken,
    };
  }
}

// Optionnel : helper de schéma si tu veux aligner avec Products
Future<void> ensureTaskSchema(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS ${TaskTable.table} (
      ${TaskTable.id} INTEGER PRIMARY KEY AUTOINCREMENT,
      ${TaskTable.taskName} TEXT NOT NULL,
      ${TaskTable.company} INTEGER,
      ${TaskTable.project} INTEGER,
      ${TaskTable.taskDescription} TEXT,
      ${TaskTable.taskToken} TEXT
    )
  ''');
}
