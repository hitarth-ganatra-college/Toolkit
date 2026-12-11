import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toolkit/core/utils/habit_schedule_utils.dart';
import 'package:toolkit/models/habit.dart';
import 'package:toolkit/models/habit_log.dart';

void main() {
  group('HabitScheduleUtils Tests', () {
    test('autoAssignWeekDays returns correct days for 3 days/week', () {
      final days = HabitScheduleUtils.autoAssignWeekDays(3);
      // Monday (0), Wednesday (2), Friday (4)
      expect(days, equals([0, 2, 4]));
    });

    test('autoAssignWeekDays returns correct days for 1 to 7 days', () {
      expect(HabitScheduleUtils.autoAssignWeekDays(1), [2]); // Wed
      expect(HabitScheduleUtils.autoAssignWeekDays(2), [0, 3]); // Mon, Thu
      expect(HabitScheduleUtils.autoAssignWeekDays(4), [0, 1, 3, 4]); // Mon, Tue, Thu, Fri
      expect(HabitScheduleUtils.autoAssignWeekDays(5), [0, 1, 2, 3, 4]); // Mon-Fri
      expect(HabitScheduleUtils.autoAssignWeekDays(7), [0, 1, 2, 3, 4, 5, 6]); // Every day
    });

    test('isScheduledOn respects daily and custom weekly schedules', () {
      final start = DateTime(2026, 9, 1);
      final dailyHabit = Habit.create(
        name: 'Drink Water',
        color: const Color(0xFF00ACC1),
        icon: const IconData(0xe123, fontFamily: 'MaterialIcons'),
        frequencyType: HabitFrequency.daily,
        startDate: start,
      );

      expect(HabitScheduleUtils.isScheduledOn(dailyHabit, DateTime(2026, 9, 21)), isTrue);

      final customHabit = Habit.create(
        name: 'Hair Wash',
        color: const Color(0xFF00897B),
        icon: const IconData(0xe123, fontFamily: 'MaterialIcons'),
        frequencyType: HabitFrequency.weekly,
        targetDaysPerWeek: 3,
        // Monday (0), Thursday (3), Sunday (6)
        scheduledDays: [0, 3, 6],
        startDate: start,
      );

      // 2026-09-21 is a Monday
      expect(HabitScheduleUtils.isScheduledOn(customHabit, DateTime(2026, 9, 21)), isTrue);
      // 2026-09-22 is Tuesday -> false
      expect(HabitScheduleUtils.isScheduledOn(customHabit, DateTime(2026, 9, 22)), isFalse);
      // 2026-09-24 is Thursday -> true
      expect(HabitScheduleUtils.isScheduledOn(customHabit, DateTime(2026, 9, 24)), isTrue);
    });

    test('currentStreak and totalCompleted calculation', () {
      final start = DateTime(2026, 9, 1);
      final habit = Habit.create(
        name: 'Workout',
        color: const Color(0xFF00897B),
        icon: const IconData(0xe123, fontFamily: 'MaterialIcons'),
        frequencyType: HabitFrequency.daily,
        goalType: HabitGoalType.totalDays,
        goalTarget: 13,
        startDate: start,
      );

      final logs = <String, HabitLogStatus>{
        '2026-09-18': HabitLogStatus.completed,
        '2026-09-19': HabitLogStatus.completed,
        '2026-09-20': HabitLogStatus.completed,
        '2026-09-21': HabitLogStatus.completed,
      };

      final streak = HabitScheduleUtils.currentStreak(habit, logs, DateTime(2026, 9, 21));
      expect(streak, equals(4));
      expect(HabitScheduleUtils.totalCompleted(logs), equals(4));
    });
  });
}
