import '../../../models/task.dart';
import '../database_helper.dart';

class TaskDao {
  final DatabaseHelper _db;
  TaskDao(this._db);

  static const _table = 'tasks';

  Future<List<Task>> getAll() async {
    final db = await _db.db;
    final rows = await db.query(
      _table,
      where: 'parent_task_id IS NULL',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<List<Task>> getByGroup(String groupId) async {
    final db = await _db.db;
    final rows = await db.query(
      _table,
      where: 'group_id = ? AND parent_task_id IS NULL',
      whereArgs: [groupId],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<List<Task>> getUncategorized() async {
    final db = await _db.db;
    final rows = await db.query(
      _table,
      where: 'group_id IS NULL AND parent_task_id IS NULL',
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Tasks due on a specific date (YYYY-MM-DD prefix match).
  Future<List<Task>> getByDate(DateTime date) async {
    final db = await _db.db;
    final iso = date.toIso8601String().substring(0, 10);
    final rows = await db.query(
      _table,
      where: "due_date LIKE ? AND parent_task_id IS NULL",
      whereArgs: ['$iso%'],
      orderBy: 'due_time ASC, sort_order ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// Tasks due within a date range.
  Future<List<Task>> getInRange(DateTime from, DateTime to) async {
    final db = await _db.db;
    final fromStr = from.toIso8601String().substring(0, 10);
    final toStr = to.toIso8601String().substring(0, 10);
    final rows = await db.query(
      _table,
      where: "due_date >= ? AND due_date <= ? AND parent_task_id IS NULL",
      whereArgs: [fromStr, toStr],
      orderBy: 'due_date ASC, due_time ASC',
    );
    return rows.map(Task.fromMap).toList();
  }

  /// All incomplete tasks with due dates in the past or earlier today.
  Future<List<Task>> getPastIncomplete() async {
    final db = await _db.db;
    final now = DateTime.now();
    final todayStr = now.toIso8601String().substring(0, 10);
    final currentTimeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    // Tasks where dueDate < today OR (dueDate == today AND dueTime < now)
    final rows = await db.query(
      _table,
      where:
          "is_completed = 0 AND parent_task_id IS NULL AND (due_date < ? OR (due_date LIKE ? AND due_time IS NOT NULL AND due_time < ?))",
      whereArgs: [todayStr, '$todayStr%', currentTimeStr],
      orderBy: 'due_date DESC, due_time DESC',
    );
    return rows.map(Task.fromMap).toList();
  }

  Future<Task?> getById(String id) async {
    final db = await _db.db;
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Task.fromMap(rows.first);
  }

  Future<void> insert(Task task) async {
    final db = await _db.db;
    await db.insert(_table, task.toMap());
  }

  Future<void> update(Task task) async {
    final db = await _db.db;
    await db.update(_table, task.toMap(),
        where: 'id = ?', whereArgs: [task.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.db;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toggleComplete(String id, bool completed) async {
    final db = await _db.db;
    await db.update(
      _table,
      {
        'is_completed': completed ? 1 : 0,
        'completed_at':
            completed ? DateTime.now().toIso8601String() : null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateSortOrders(List<String> orderedIds) async {
    final db = await _db.db;
    final batch = db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update(_table, {'sort_order': i},
          where: 'id = ?', whereArgs: [orderedIds[i]]);
    }
    await batch.commit(noResult: true);
  }
}
