import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme.dart';
import '../core/utils/app_date_utils.dart';
import '../core/utils/habit_schedule_utils.dart';
import '../models/task.dart';
import 'habit_provider.dart';
import 'task_provider.dart';

/// The currently selected day in the calendar / dashboard strip.
final selectedDayProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// The focused month shown by TableCalendar.
final calendarFocusProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

Color _calendarTaskPriorityColor(TaskPriority p) {
  switch (p) {
    case TaskPriority.high:
      return AppTheme.errorRed;
    case TaskPriority.medium:
      return AppTheme.warningAmber;
    case TaskPriority.low:
      return AppTheme.seedColor;
  }
}

/// Provides a map of normalized DateTime -> `List<Color>` for a window around today.
/// Automatically recomputes whenever tasks or habits change in Riverpod.
final calendarEventsSummaryProvider =
    FutureProvider<Map<DateTime, List<Color>>>((ref) async {
  // Watch tasks and habits so we update proactively
  final allTasks = await ref.watch(taskProvider.future);
  final allHabits = await ref.watch(habitProvider.future);

  final today = AppDateUtils.today();
  final map = <DateTime, List<Color>>{};

  // Range of ±60 days
  for (int i = -60; i <= 60; i++) {
    final day = today.add(Duration(days: i));
    final key = DateTime(day.year, day.month, day.day);
    final colors = <Color>[];

    // Tasks due on day
    final dayTasks = allTasks.where((t) {
      if (t.dueDate == null) return false;
      return t.dueDate!.year == day.year &&
          t.dueDate!.month == day.month &&
          t.dueDate!.day == day.day;
    });
    for (final t in dayTasks) {
      colors.add(_calendarTaskPriorityColor(t.priority));
    }

    // Habits scheduled on day
    for (final h in allHabits) {
      if (HabitScheduleUtils.isScheduledOn(h, day)) {
        colors.add(h.color);
      }
    }

    if (colors.isNotEmpty) {
      map[key] = colors;
    }
  }

  return map;
});
