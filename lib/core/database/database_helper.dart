import 'dart:io';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (Platform.isWindows || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'toolkit.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        icon_code_point INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        group_id TEXT,
        title TEXT NOT NULL,
        description TEXT,
        due_date TEXT,
        due_time TEXT,
        priority INTEGER NOT NULL DEFAULT 1,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        parent_task_id TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (group_id) REFERENCES groups(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE habits (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        color_value INTEGER NOT NULL,
        icon_code_point INTEGER NOT NULL,
        frequency_type INTEGER NOT NULL DEFAULT 0,
        target_days_per_week INTEGER,
        target_days_per_month INTEGER,
        scheduled_days TEXT NOT NULL DEFAULT '[]',
        auto_assign_days INTEGER NOT NULL DEFAULT 1,
        goal_type INTEGER NOT NULL DEFAULT 0,
        goal_target INTEGER,
        end_date TEXT,
        reminder_time TEXT,
        start_date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE habit_logs (
        id TEXT PRIMARY KEY,
        habit_id TEXT NOT NULL,
        date TEXT NOT NULL,
        status INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE,
        UNIQUE (habit_id, date)
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        entity_type INTEGER NOT NULL,
        entity_id TEXT NOT NULL,
        minutes_before INTEGER NOT NULL,
        scheduled_date_time TEXT,
        notif_id INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Indexes for common queries
    await db.execute(
        'CREATE INDEX idx_tasks_group ON tasks(group_id)');
    await db.execute(
        'CREATE INDEX idx_tasks_due ON tasks(due_date)');
    await db.execute(
        'CREATE INDEX idx_habit_logs_habit ON habit_logs(habit_id)');
    await db.execute(
        'CREATE INDEX idx_habit_logs_date ON habit_logs(date)');
    await db.execute(
        'CREATE INDEX idx_reminders_entity ON reminders(entity_id, entity_type)');
  }

  Future<void> onForeignKeys(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }
}

extension DatabaseHelperX on Database {
  // Convenience: run with foreign keys on
  static Future<void> enableForeignKeys(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }
}
