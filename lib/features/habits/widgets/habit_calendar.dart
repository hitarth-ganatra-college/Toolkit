import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/habit_schedule_utils.dart';
import '../../../models/habit.dart';
import '../../../models/habit_log.dart';

/// A 3-month mini heat-map calendar (current month + 2 months back).
///
/// Each day square is colored:
/// - Green  → completed
/// - Red    → failed or implicit fail (scheduled, past, not completed)
/// - Teal   → scheduled but today or future (not yet due)
/// - Transparent/gray → not a scheduled day
class HabitCalendarWidget extends StatelessWidget {
  const HabitCalendarWidget({
    super.key,
    required this.habit,
    required this.logsByDate,
  });

  final Habit habit;

  /// Map of "YYYY-MM-DD" → [HabitLogStatus]
  final Map<String, HabitLogStatus> logsByDate;

  static const double _daySize = 28.0;
  static const double _daySpacing = 3.0;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final months = <DateTime>[
      DateTime(today.year, today.month - 2, 1),
      DateTime(today.year, today.month - 1, 1),
      DateTime(today.year, today.month, 1),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: months
          .map((monthStart) => _MonthGrid(
                key: ValueKey('${monthStart.year}-${monthStart.month}'),
                monthStart: monthStart,
                today: today,
                habit: habit,
                logsByDate: logsByDate,
              ))
          .toList(),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.monthStart,
    required this.today,
    required this.habit,
    required this.logsByDate,
  });

  final DateTime monthStart;
  final DateTime today;
  final Habit habit;
  final Map<String, HabitLogStatus> logsByDate;

  static const double _daySize = HabitCalendarWidget._daySize;
  static const double _daySpacing = HabitCalendarWidget._daySpacing;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final monthLabel =
        DateFormat('MMMM yyyy').format(monthStart);

    // Days in this month
    final daysInMonth =
        DateTime(monthStart.year, monthStart.month + 1, 0).day;

    // Weekday of the 1st: Mon=1 … Sun=7 → convert to 0-indexed (Mon=0)
    final firstWeekday = (monthStart.weekday - 1); // 0=Mon…6=Sun

    // Build 7-col grid cells
    final totalCells = firstWeekday + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month label
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              monthLabel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: cs.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          // Weekday header
          _buildWeekdayHeader(context),
          const SizedBox(height: 4),
          // Day grid
          ...List.generate(rows, (rowIndex) {
            return Padding(
              padding: const EdgeInsets.only(bottom: _daySpacing),
              child: Row(
                children: List.generate(7, (colIndex) {
                  final cellIndex = rowIndex * 7 + colIndex;
                  final dayNumber = cellIndex - firstWeekday + 1;

                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    // Empty cell
                    return const SizedBox(
                      width: _daySize + _daySpacing,
                      height: _daySize,
                    );
                  }

                  final date = DateTime(
                      monthStart.year, monthStart.month, dayNumber);
                  return Padding(
                    padding: const EdgeInsets.only(right: _daySpacing),
                    child: _DaySquare(
                      date: date,
                      today: today,
                      habit: habit,
                      logsByDate: logsByDate,
                      size: _daySize,
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWeekdayHeader(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Row(
      children: labels
          .map((l) => SizedBox(
                width: _daySize + _daySpacing,
                child: Text(
                  l,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withOpacity(0.4),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class _DaySquare extends StatelessWidget {
  const _DaySquare({
    required this.date,
    required this.today,
    required this.habit,
    required this.logsByDate,
    required this.size,
  });

  final DateTime date;
  final DateTime today;
  final Habit habit;
  final Map<String, HabitLogStatus> logsByDate;
  final double size;

  String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  bool get _isToday =>
      date.year == today.year &&
      date.month == today.month &&
      date.day == today.day;

  bool get _isFuture => date.isAfter(today);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final scheduled = HabitScheduleUtils.isScheduledOn(habit, date);
    final key = _dateKey(date);
    final status = logsByDate[key];

    Color squareColor;
    Color textColor;

    if (!scheduled) {
      squareColor = cs.surfaceContainerHighest.withOpacity(0.4);
      textColor = cs.onSurface.withOpacity(0.25);
    } else if (status == HabitLogStatus.completed) {
      squareColor = const Color(0xFF43A047); // green
      textColor = Colors.white;
    } else if (_isFuture || _isToday) {
      // Scheduled but not yet due
      squareColor = const Color(0xFF00897B).withOpacity(0.18);
      textColor = const Color(0xFF00897B);
    } else {
      // Past scheduled day with no completed log → implicit fail
      final isFailed = status == HabitLogStatus.failed;
      squareColor = isFailed
          ? const Color(0xFFE53935).withOpacity(0.8)
          : const Color(0xFFE53935).withOpacity(0.55);
      textColor = Colors.white;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: squareColor,
        borderRadius: BorderRadius.circular(5),
        border: _isToday
            ? Border.all(color: cs.primary, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        '${date.day}',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: _isToday ? FontWeight.w800 : FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }
}
