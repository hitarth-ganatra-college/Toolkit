import '../../../models/task_group.dart';
import '../database_helper.dart';

class GroupDao {
  final DatabaseHelper _db;
  GroupDao(this._db);

  static const _table = 'groups';

  Future<List<TaskGroup>> getAll() async {
    final db = await _db.db;
    final rows = await db.query(_table, orderBy: 'sort_order ASC, created_at ASC');
    return rows.map(TaskGroup.fromMap).toList();
  }

  Future<TaskGroup?> getById(String id) async {
    final db = await _db.db;
    final rows = await db.query(_table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : TaskGroup.fromMap(rows.first);
  }

  Future<void> insert(TaskGroup group) async {
    final db = await _db.db;
    await db.insert(_table, group.toMap());
  }

  Future<void> update(TaskGroup group) async {
    final db = await _db.db;
    await db.update(_table, group.toMap(), where: 'id = ?', whereArgs: [group.id]);
  }

  Future<void> delete(String id) async {
    final db = await _db.db;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateSortOrders(List<String> orderedIds) async {
    final db = await _db.db;
    final batch = db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update(
        _table,
        {'sort_order': i},
        where: 'id = ?',
        whereArgs: [orderedIds[i]],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> insertDefaults() async {
    final existing = await getAll();
    if (existing.isNotEmpty) return;
    for (final g in TaskGroup.defaults) {
      await insert(g);
    }
  }
}
