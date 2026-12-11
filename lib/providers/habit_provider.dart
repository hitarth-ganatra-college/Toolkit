import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/dao/habit_dao.dart';
import '../core/database/database_helper.dart';
import '../core/notifications/notification_service.dart';
import '../core/utils/habit_schedule_utils.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import '../models/reminder.dart';

// ──────────────────────────── DAO Provider ────────────────────────────

final habitDaoProvider = Provider<HabitDao>((ref) {
  return HabitDao(DatabaseHelper.instance);
});

// ──────────────────────────── All Habits ────────────────────────────

class HabitNotifier extends AsyncNotifier<List<Habit>> {
  late HabitDao _dao;

  @override
  Future<List<Habit>> build() async {
    _dao = ref.read(habitDaoProvider);
    return _dao.getAll();
  }

  Future<void> add(Habit habit) async {
    await _dao.insert(habit);
    await _scheduleReminder(habit);
    ref.invalidateSelf();
  }

  Future<void> updateHabit(Habit habit) async {
    await _dao.update(habit);
    // Cancel old reminders, reschedule new
    final oldReminders = await _dao.getRemindersForEntity(
        habit.id, ReminderEntityType.habit);
    await NotificationService.instance.cancelHabitReminders(
        oldReminders.map((r) => r.notifId).toList());
    await _dao.deleteRemindersForEntity(habit.id, ReminderEntityType.habit);
    await _scheduleReminder(habit);
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    final reminders =
        await _dao.getRemindersForEntity(id, ReminderEntityType.habit);
    await NotificationService.instance.cancelHabitReminders(
        reminders.map((r) => r.notifId).toList());
    await _dao.delete(id);
    ref.invalidateSelf();
  }

  Future<void> _scheduleReminder(Habit habit) async {
    if (habit.reminderTime == null) return;
    final days = habit.scheduledDays.isEmpty ? [0] : habit.scheduledDays;
    final notifIds = List.generate(
        days.length,
        (i) => NotificationService.notifIdFor(habit.id, offset: i));

    await NotificationService.instance.scheduleHabitReminders(
      habit: habit,
      notifIds: notifIds,
    );

    // Persist reminder records
    for (var i = 0; i < days.length; i++) {
      await _dao.insertReminder(Reminder.create(
        entityType: ReminderEntityType.habit,
        entityId: habit.id,
        minutesBefore: 0,
        notifId: notifIds[i],
      ));
    }
  }
}

final habitProvider =
    AsyncNotifierProvider<HabitNotifier, List<Habit>>(HabitNotifier.new);

// ──────────────────────────── Logs ────────────────────────────

final habitLogsProvider =
    FutureProvider.family<List<HabitLog>, String>((ref, habitId) async {
  final dao = ref.read(habitDaoProvider);
  return dao.getLogsForHabit(habitId);
});

final habitLogsByDateProvider =
    FutureProvider.family<List<HabitLog>, DateTime>((ref, date) async {
  final dao = ref.read(habitDaoProvider);
  return dao.getLogsForDate(date);
});

// ──────────────────────────── Habit Stats ────────────────────────────

class HabitStats {
  final int totalCompleted;
  final int totalFailed;
  final int currentStreak;
  final int longestStreak;
  final int goalTarget;
  final int remainingDays;
  final Map<String, HabitLogStatus> logsByDate;

  const HabitStats({
    required this.totalCompleted,
    required this.totalFailed,
    required this.currentStreak,
    required this.longestStreak,
    required this.goalTarget,
    required this.remainingDays,
    required this.logsByDate,
  });
}

final habitStatsProvider =
    FutureProvider.family<HabitStats, String>((ref, habitId) async {
  final dao = ref.read(habitDaoProvider);
  final habit = await dao.getById(habitId);
  if (habit == null) {
    return HabitStats(
        totalCompleted: 0,
        totalFailed: 0,
        currentStreak: 0,
        longestStreak: 0,
        goalTarget: 0,
        remainingDays: 0,
        logsByDate: {});
  }
  final logs = await dao.getLogsForHabit(habitId);
  final logsByDate = {
    for (final l in logs)
      '${l.date.year.toString().padLeft(4, '0')}-'
          '${l.date.month.toString().padLeft(2, '0')}-'
          '${l.date.day.toString().padLeft(2, '0')}': l.status
  };
  final today = DateTime.now();
  final completed = HabitScheduleUtils.totalCompleted(logsByDate);
  final failed = HabitScheduleUtils.implicitFailedDays(habit, logsByDate, today);
  final current = HabitScheduleUtils.currentStreak(habit, logsByDate, today);
  final longest = HabitScheduleUtils.longestStreak(habit, logsByDate, today);
  final goal = habit.goalTarget ?? 0;
  final remaining = (goal - completed).clamp(0, goal);

  return HabitStats(
    totalCompleted: completed,
    totalFailed: failed,
    currentStreak: current,
    longestStreak: longest,
    goalTarget: goal,
    remainingDays: remaining,
    logsByDate: logsByDate,
  );
});

// ──────────────────────────── Habits due today ────────────────────────────

final habitsForDateProvider =
    FutureProvider.family<List<Habit>, DateTime>((ref, date) async {
  final habits = await ref.watch(habitProvider.future);
  return habits
      .where((h) => HabitScheduleUtils.isScheduledOn(h, date))
      .toList();
});
