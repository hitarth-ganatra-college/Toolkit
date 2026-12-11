import '../../models/habit.dart';
import '../../models/habit_log.dart';

/// All logic for determining which days a habit is scheduled on,
/// and whether a habit is due on a given date.
class HabitScheduleUtils {
  HabitScheduleUtils._();

  /// Auto-assigns evenly-spaced days of week for a given target count.
  /// Returns 0-indexed days: 0=Mon, 1=Tue, 2=Wed, 3=Thu, 4=Fri, 5=Sat, 6=Sun
  static List<int> autoAssignWeekDays(int targetDays) {
    assert(targetDays >= 1 && targetDays <= 7);
    switch (targetDays) {
      case 1:
        return [2]; // Wednesday
      case 2:
        return [0, 3]; // Mon, Thu
      case 3:
        return [0, 2, 4]; // Mon, Wed, Fri
      case 4:
        return [0, 1, 3, 4]; // Mon, Tue, Thu, Fri
      case 5:
        return [0, 1, 2, 3, 4]; // Mon–Fri
      case 6:
        return [0, 1, 2, 3, 4, 5]; // Mon–Sat
      case 7:
        return [0, 1, 2, 3, 4, 5, 6]; // Every day
      default:
        return [];
    }
  }

  /// Auto-assigns evenly-spaced days of month for a given target count.
  /// Returns 1-indexed day numbers (1–28 max to be safe across all months).
  static List<int> autoAssignMonthDays(int targetDays) {
    if (targetDays <= 0) return [];
    if (targetDays >= 28) {
      return List.generate(28, (i) => i + 1);
    }
    final interval = 28 / targetDays;
    return List.generate(
      targetDays,
      (i) => (interval * i + interval / 2).round().clamp(1, 28),
    );
  }

  /// Returns whether [habit] is scheduled on [date].
  static bool isScheduledOn(Habit habit, DateTime date) {
    // Normalize to midnight
    final d = DateTime(date.year, date.month, date.day);
    final start = DateTime(
        habit.startDate.year, habit.startDate.month, habit.startDate.day);

    if (d.isBefore(start)) return false;

    if (habit.endDate != null) {
      final end = DateTime(
          habit.endDate!.year, habit.endDate!.month, habit.endDate!.day);
      if (d.isAfter(end)) return false;
    }

    switch (habit.frequencyType) {
      case HabitFrequency.daily:
        return true;

      case HabitFrequency.weekly:
        // weekday: Mon=1…Sun=7 → convert to 0-indexed (Mon=0)
        final dayIndex = date.weekday - 1;
        return habit.scheduledDays.contains(dayIndex);

      case HabitFrequency.monthly:
        // scheduledDays stores 1-indexed day-of-month values
        return habit.scheduledDays.contains(date.day);
    }
  }

  /// Returns all scheduled dates for [habit] within [from]…[to] (inclusive).
  static List<DateTime> scheduledDatesInRange(
      Habit habit, DateTime from, DateTime to) {
    final result = <DateTime>[];
    var current = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);

    while (!current.isAfter(end)) {
      if (isScheduledOn(habit, current)) {
        result.add(current);
      }
      current = current.add(const Duration(days: 1));
    }
    return result;
  }

  /// Computes the current streak (consecutive scheduled days all completed),
  /// counting backwards from [today] (or yesterday if today not yet logged).
  static int currentStreak(
    Habit habit,
    Map<String, HabitLogStatus> logsByDate, // "YYYY-MM-DD" → status
    DateTime today,
  ) {
    int streak = 0;
    var check = DateTime(today.year, today.month, today.day);

    while (true) {
      if (!isScheduledOn(habit, check)) {
        // Not a scheduled day — skip backwards
        check = check.subtract(const Duration(days: 1));
        if (check.isBefore(DateTime(
            habit.startDate.year,
            habit.startDate.month,
            habit.startDate.day))) break;
        continue;
      }

      final key = _dateKey(check);
      final status = logsByDate[key];

      if (status == HabitLogStatus.completed) {
        streak++;
        check = check.subtract(const Duration(days: 1));
        if (check.isBefore(DateTime(habit.startDate.year,
            habit.startDate.month, habit.startDate.day))) break;
      } else {
        // Not logged or failed — streak broken
        break;
      }
    }

    return streak;
  }

  /// Computes the longest ever streak.
  static int longestStreak(
    Habit habit,
    Map<String, HabitLogStatus> logsByDate,
    DateTime today,
  ) {
    final start = DateTime(
        habit.startDate.year, habit.startDate.month, habit.startDate.day);
    final end = DateTime(today.year, today.month, today.day);

    int longest = 0;
    int current = 0;
    var d = start;

    while (!d.isAfter(end)) {
      if (isScheduledOn(habit, d)) {
        final status = logsByDate[_dateKey(d)];
        if (status == HabitLogStatus.completed) {
          current++;
          if (current > longest) longest = current;
        } else {
          current = 0;
        }
      }
      d = d.add(const Duration(days: 1));
    }

    return longest;
  }

  /// Total completed days from start to today.
  static int totalCompleted(Map<String, HabitLogStatus> logsByDate) {
    return logsByDate.values
        .where((s) => s == HabitLogStatus.completed)
        .length;
  }

  /// Counts past scheduled days that have no log entry (implicitly failed).
  static int implicitFailedDays(
    Habit habit,
    Map<String, HabitLogStatus> logsByDate,
    DateTime today,
  ) {
    int count = 0;
    final yesterday = DateTime(today.year, today.month, today.day)
        .subtract(const Duration(days: 1));
    final start = DateTime(
        habit.startDate.year, habit.startDate.month, habit.startDate.day);

    var d = start;
    while (!d.isAfter(yesterday)) {
      if (isScheduledOn(habit, d)) {
        final status = logsByDate[_dateKey(d)];
        if (status == null || status == HabitLogStatus.failed) {
          count++;
        }
      }
      d = d.add(const Duration(days: 1));
    }
    return count;
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
