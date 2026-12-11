import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../app/theme.dart';
import '../../core/utils/app_date_utils.dart';
import '../../models/habit.dart';
import '../../models/task.dart';
import '../../providers/calendar_provider.dart';
import '../../providers/habit_provider.dart';
import '../../providers/task_provider.dart';
import 'widgets/event_chip.dart';

// ──────────────────────────────────────────────────────────────────────────────
// Combined events provider
// ──────────────────────────────────────────────────────────────────────────────

/// Holds both tasks and habits for a given [DateTime] day.
class _DayEvents {
  const _DayEvents({required this.tasks, required this.habits});
  final List<Task> tasks;
  final List<Habit> habits;

  bool get isEmpty => tasks.isEmpty && habits.isEmpty;
  int get length => tasks.length + habits.length;
}

final _dayEventsProvider =
    FutureProvider.family<_DayEvents, DateTime>((ref, date) async {
  final tasks = await ref.watch(tasksByDateProvider(date).future);
  final habits = await ref.watch(habitsForDateProvider(date).future);
  return _DayEvents(tasks: tasks, habits: habits);
});

// ──────────────────────────────────────────────────────────────────────────────
// CalendarScreen
// ──────────────────────────────────────────────────────────────────────────────

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final selectedDay = ref.watch(selectedDayProvider);
    final focusedDay = ref.watch(calendarFocusProvider);

    final summaryMap = ref.watch(calendarEventsSummaryProvider).maybeWhen(
          data: (map) => map,
          orElse: () => const <DateTime, List<Color>>{},
        );

    final dayEventsAsync = ref.watch(_dayEventsProvider(selectedDay));

    List<Color> eventLoader(DateTime day) {
      final key = DateTime(day.year, day.month, day.day);
      return summaryMap[key] ?? [];
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          // Jump to today
          IconButton(
            icon: const Icon(Icons.today_rounded),
            tooltip: 'Today',
            onPressed: () {
              final today = AppDateUtils.today();
              ref.read(selectedDayProvider.notifier).state = today;
              ref.read(calendarFocusProvider.notifier).state = today;
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // ── TableCalendar ──────────────────────────────────────────────────
          TableCalendar<Color>(
            firstDay: DateTime(2020),
            lastDay: DateTime(2099),
            focusedDay: focusedDay,
            calendarFormat: CalendarFormat.month,
            rowHeight: 52,
            daysOfWeekHeight: 24,
            selectedDayPredicate: (d) =>
                AppDateUtils.isSameDay(d, selectedDay),
            eventLoader: eventLoader,
            onDaySelected: (selected, focused) {
              final s = DateTime(selected.year, selected.month, selected.day);
              final f = DateTime(focused.year, focused.month, focused.day);
              ref.read(selectedDayProvider.notifier).state = s;
              ref.read(calendarFocusProvider.notifier).state = f;
            },
            onPageChanged: (focused) {
              ref.read(calendarFocusProvider.notifier).state =
                  DateTime(focused.year, focused.month, focused.day);
            },
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return const SizedBox.shrink();
                // Show up to 4 distinct colored dots
                final displayDots = events.take(4).toList();
                final hasMore = events.length > 4;
                final isSelectedDay =
                    AppDateUtils.isSameDay(day, selectedDay);
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...displayDots.map(
                          (c) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: isSelectedDay ? Colors.white : c,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        if (hasMore)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            width: 3.5,
                            height: 3.5,
                            decoration: BoxDecoration(
                              color: isSelectedDay
                                  ? Colors.white70
                                  : cs.onSurfaceVariant.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            calendarStyle: CalendarStyle(
              cellMargin: const EdgeInsets.fromLTRB(4, 2, 4, 10),
              // Selected day
              selectedDecoration: const BoxDecoration(
                color: AppTheme.seedColor,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              // Today
              todayDecoration: BoxDecoration(
                color: AppTheme.seedColor.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(
                color: cs.primary,
                fontWeight: FontWeight.w700,
              ),
              outsideDaysVisible: false,
              weekendTextStyle: TextStyle(color: cs.error.withOpacity(0.8)),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: theme.textTheme.titleMedium!,
              leftChevronIcon:
                  Icon(Icons.chevron_left, color: cs.onSurface),
              rightChevronIcon:
                  Icon(Icons.chevron_right, color: cs.onSurface),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: theme.textTheme.labelSmall!
                  .copyWith(color: cs.onSurfaceVariant),
              weekendStyle: theme.textTheme.labelSmall!
                  .copyWith(color: cs.error.withOpacity(0.7)),
            ),
          ),

          const Divider(height: 1),

          // ── Events for selected day ────────────────────────────────────────
          Expanded(
            child: dayEventsAsync.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (events) {
                if (events.isEmpty) {
                  return _EmptyDay(date: selectedDay);
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    // Date header
                    Text(
                      AppDateUtils.relativeDayLabel(selectedDay),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tasks section
                    if (events.tasks.isNotEmpty) ...[
                      _SectionLabel(
                          label: 'Tasks (${events.tasks.length})'),
                      ...events.tasks.map(
                          (t) => _TaskEventTile(task: t)),
                      const SizedBox(height: 8),
                    ],

                    // Habits section
                    if (events.habits.isNotEmpty) ...[
                      _SectionLabel(
                          label: 'Habits (${events.habits.length})'),
                      ...events.habits.map((h) =>
                          _HabitEventTile(
                            habit: h,
                            date: selectedDay,
                          )),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section label ──────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

// ── Task event tile ────────────────────────────────────────────────────────────

class _TaskEventTile extends StatelessWidget {
  const _TaskEventTile({required this.task});
  final Task task;

  static Color _pColor(TaskPriority p, ColorScheme cs) {
    switch (p) {
      case TaskPriority.high:
        return AppTheme.errorRed;
      case TaskPriority.medium:
        return AppTheme.warningAmber;
      case TaskPriority.low:
        return cs.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: EventChip(
        color: _pColor(task.priority, cs),
        icon: task.isCompleted
            ? Icons.task_alt_rounded
            : Icons.radio_button_unchecked,
        title: task.dueTime != null
            ? '${AppDateUtils.formatTimeString(task.dueTime!)}  ${task.title}'
            : task.title,
        onTap: () => context.push('/tasks/edit/${task.id}'),
      ),
    );
  }
}

// ── Habit event tile ───────────────────────────────────────────────────────────

class _HabitEventTile extends ConsumerWidget {
  const _HabitEventTile({required this.habit, required this.date});
  final Habit habit;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(habitLogsByDateProvider(date));
    final isDone = logsAsync.maybeWhen(
      data: (logs) =>
          logs.any((l) => l.habitId == habit.id && l.isCompleted),
      orElse: () => false,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: EventChip(
        color: habit.color,
        icon: isDone ? Icons.check_circle_rounded : habit.icon,
        title: habit.name,
        onTap: () => context.push('/habits/detail/${habit.id}'),
      ),
    );
  }
}

// ── Empty day ──────────────────────────────────────────────────────────────────

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_available_rounded,
              size: 48, color: cs.outlineVariant),
          const SizedBox(height: 12),
          Text(
            'Nothing on ${AppDateUtils.relativeDayLabel(date)}',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
