import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/dao/task_dao.dart';
import '../core/database/database_helper.dart';
import '../core/notifications/notification_service.dart';
import '../models/reminder.dart';
import '../models/task.dart';

// ──────────────────────────── DAO Provider ────────────────────────────

final taskDaoProvider = Provider<TaskDao>((ref) {
  return TaskDao(DatabaseHelper.instance);
});

// ──────────────────────────── All Tasks ────────────────────────────

class TaskNotifier extends AsyncNotifier<List<Task>> {
  late TaskDao _dao;

  @override
  Future<List<Task>> build() async {
    _dao = ref.read(taskDaoProvider);
    return _dao.getAll();
  }

  Future<void> add(Task task) async {
    await _dao.insert(task);
    ref.invalidateSelf();
  }

  Future<void> updateTask(Task task) async {
    await _dao.update(task);
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    await _dao.delete(id);
    ref.invalidateSelf();
  }

  Future<void> toggleComplete(String id, bool completed) async {
    await _dao.toggleComplete(id, completed);
    ref.invalidateSelf();
  }

  Future<void> reorder(List<String> orderedIds) async {
    await _dao.updateSortOrders(orderedIds);
    ref.invalidateSelf();
  }
}

final taskProvider =
    AsyncNotifierProvider<TaskNotifier, List<Task>>(TaskNotifier.new);

// ──────────────────────────── Tasks by Group ────────────────────────────

final tasksByGroupProvider =
    FutureProvider.family<List<Task>, String>((ref, groupId) async {
  final dao = ref.read(taskDaoProvider);
  // Rebuild when tasks change
  ref.watch(taskProvider);
  return dao.getByGroup(groupId);
});

// ──────────────────────────── Tasks by Date ────────────────────────────

final tasksByDateProvider =
    FutureProvider.family<List<Task>, DateTime>((ref, date) async {
  final dao = ref.read(taskDaoProvider);
  ref.watch(taskProvider);
  return dao.getByDate(date);
});

// ──────────────────────────── Upcoming (7 days) ────────────────────────────

final upcomingTasksProvider = FutureProvider<List<Task>>((ref) async {
  final dao = ref.read(taskDaoProvider);
  ref.watch(taskProvider);
  final now = DateTime.now();
  final from = DateTime(now.year, now.month, now.day);
  final to = from.add(const Duration(days: 7));
  return dao.getInRange(from, to);
});

// ──────────────────────────── Past / Missed Incomplete Tasks ─────────────────

final pastTasksProvider = FutureProvider<List<Task>>((ref) async {
  final dao = ref.read(taskDaoProvider);
  ref.watch(taskProvider);
  return dao.getPastIncomplete();
});

// ──────────────────────────── Reminders for a Task ────────────────────────────

final taskRemindersProvider =
    FutureProvider.family<List<Reminder>, String>((ref, taskId) async {
  // Reminders stored via habit_dao (shared reminders table)
  // Using raw DB query through TaskDao
  final db = await DatabaseHelper.instance.db;
  final rows = await db.query(
    'reminders',
    where: 'entity_id = ? AND entity_type = ?',
    whereArgs: [taskId, ReminderEntityType.task.index],
  );
  return rows.map(Reminder.fromMap).toList();
});

// ──────────────────────────── Notif ID counter ────────────────────────────

/// Generates a unique notif int ID for a task+offset combination.
int taskNotifId(String taskId, int offset) =>
    NotificationService.notifIdFor(taskId, offset: offset);
