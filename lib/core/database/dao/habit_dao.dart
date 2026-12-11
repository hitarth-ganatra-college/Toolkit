import 'package:sqflite/sqflite.dart';

import '../../../models/habit.dart';
import '../../../models/habit_log.dart';
import '../../../models/reminder.dart';
import '../database_helper.dart';

class HabitDao {
  final DatabaseHelper _db;
  HabitDao(this._db);

  static const _habits = 'habits';
  static const _logs = 'habit_logs';
  static const _reminders = 'reminders';

  // ──────────────────────────── Habits ────────────────────────────

  Future<List<Habit>> getAll() async {
    final db = await _db.db;
    final rows =
        await db.query(_habits, orderBy: 'created_at ASC');
    return rows.map(Habit.fromMap).toList();
  }

  Future<Habit?> getById(String id) async {
    final db = await _db.db;
    final rows =
        await db.query(_habits, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Habit.fromMap(rows.first);
  }

  Future<void> insert(Habit habit) async {
    final db = await _db.db;
    await db.insert(_habits, habit.toMap());
  }

  Future<void> update(Habit habit) async {
    final db = await _db.db;
    await db.update(_habits, habit.toMap(),
        where: 'id = ?', whereArgs: [habit.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.db;
    // habit_logs cascade-delete via FK
    await db.delete(_habits, where: 'id = ?', whereArgs: [id]);
    // Also delete reminders for this habit
    await db.delete(_reminders,
        where: 'entity_id = ? AND entity_type = ?',
        whereArgs: [id, ReminderEntityType.habit.index]);
  }

  // ──────────────────────────── Logs ────────────────────────────

  Future<List<HabitLog>> getLogsForHabit(String habitId) async {
    final db = await _db.db;
    final rows = await db.query(_logs,
        where: 'habit_id = ?',
        whereArgs: [habitId],
        orderBy: 'date ASC');
    return rows.map(HabitLog.fromMap).toList();
  }

  Future<List<HabitLog>> getLogsForHabitInRange(
      String habitId, DateTime from, DateTime to) async {
    final db = await _db.db;
    final fromStr = _dateKey(from);
    final toStr = _dateKey(to);
    final rows = await db.query(
      _logs,
      where: 'habit_id = ? AND date >= ? AND date <= ?',
      whereArgs: [habitId, fromStr, toStr],
      orderBy: 'date ASC',
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  Future<HabitLog?> getLogForDate(String habitId, DateTime date) async {
    final db = await _db.db;
    final rows = await db.query(
      _logs,
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, _dateKey(date)],
    );
    return rows.isEmpty ? null : HabitLog.fromMap(rows.first);
  }

  /// Inserts or replaces a log entry (upsert via UNIQUE constraint).
  Future<void> upsertLog(HabitLog log) async {
    final db = await _db.db;
    await db.insert(
      _logs,
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteLog(String habitId, DateTime date) async {
    final db = await _db.db;
    await db.delete(
      _logs,
      where: 'habit_id = ? AND date = ?',
      whereArgs: [habitId, _dateKey(date)],
    );
  }

  /// All logs across all habits for a given date (for dashboard/calendar).
  Future<List<HabitLog>> getLogsForDate(DateTime date) async {
    final db = await _db.db;
    final rows = await db.query(
      _logs,
      where: 'date = ?',
      whereArgs: [_dateKey(date)],
    );
    return rows.map(HabitLog.fromMap).toList();
  }

  // ──────────────────────────── Reminders ────────────────────────────

  Future<List<Reminder>> getRemindersForEntity(
      String entityId, ReminderEntityType type) async {
    final db = await _db.db;
    final rows = await db.query(
      _reminders,
      where: 'entity_id = ? AND entity_type = ?',
      whereArgs: [entityId, type.index],
    );
    return rows.map(Reminder.fromMap).toList();
  }

  Future<void> insertReminder(Reminder r) async {
    final db = await _db.db;
    await db.insert(_reminders, r.toMap());
  }

  Future<void> deleteReminder(String id) async {
    final db = await _db.db;
    await db.delete(_reminders, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteRemindersForEntity(
      String entityId, ReminderEntityType type) async {
    final db = await _db.db;
    await db.delete(
      _reminders,
      where: 'entity_id = ? AND entity_type = ?',
      whereArgs: [entityId, type.index],
    );
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
