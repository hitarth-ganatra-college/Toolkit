import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/app_date_utils.dart';
import '../../models/habit.dart';
import '../../models/habit_log.dart';
import '../../providers/habit_provider.dart';
import 'widgets/habit_card.dart';

// ──────────────────── Filter enum ────────────────────────────────────────────

enum _HabitFilter { all, dueToday, daily, weekly, monthly }

// ──────────────────── Screen ──────────────────────────────────────────────────

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  _HabitFilter _filter = _HabitFilter.all;

  @override
  Widget build(BuildContext context) {
    final habitsAsync = ref.watch(habitProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits'),
        actions: [
          _FilterMenuButton(
            current: _filter,
            onSelected: (f) => setState(() => _filter = f),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/habits/new'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Habit'),
      ),
      body: habitsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text('Error loading habits: $e'),
        ),
        data: (habits) {
          final filtered = _applyFilter(habits);
          if (filtered.isEmpty) {
            return _EmptyState(
              filter: _filter,
              onCreateTap: () => context.push('/habits/new'),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) {
              final useGrid = constraints.maxWidth >= 600;
              if (useGrid) {
                return _HabitGrid(
                  habits: filtered,
                  onNavigate: (h) =>
                      context.push('/habits/detail/${h.id}'),
                  onMarkDone: _markDone,
                  onUndoMark: _undoMark,
                );
              }
              return _HabitList(
                habits: filtered,
                onNavigate: (h) =>
                    context.push('/habits/detail/${h.id}'),
                onMarkDone: _markDone,
                onUndoMark: _undoMark,
              );
            },
          );
        },
      ),
    );
  }

  List<Habit> _applyFilter(List<Habit> habits) {
    final today = AppDateUtils.today();
    switch (_filter) {
      case _HabitFilter.all:
        return habits;
      case _HabitFilter.dueToday:
        return habits.where((h) {
          // Use HabitScheduleUtils via provider
          final logsAsync =
              ref.read(habitsForDateProvider(today));
          return logsAsync.maybeWhen(
            data: (list) => list.any((x) => x.id == h.id),
            orElse: () => false,
          );
        }).toList();
      case _HabitFilter.daily:
        return habits
            .where((h) => h.frequencyType == HabitFrequency.daily)
            .toList();
      case _HabitFilter.weekly:
        return habits
            .where((h) => h.frequencyType == HabitFrequency.weekly)
            .toList();
      case _HabitFilter.monthly:
        return habits
            .where((h) => h.frequencyType == HabitFrequency.monthly)
            .toList();
    }
  }

  Future<void> _markDone(Habit habit) async {
    final dao = ref.read(habitDaoProvider);
    final today = AppDateUtils.today();
    final log = HabitLog.create(
      habitId: habit.id,
      date: today,
      status: HabitLogStatus.completed,
    );
    await dao.upsertLog(log);
    // Invalidate logs so the card refreshes
    ref.invalidate(habitLogsProvider(habit.id));
    ref.invalidate(habitLogsByDateProvider(today));
    ref.invalidate(habitStatsProvider(habit.id));
  }

  Future<void> _undoMark(Habit habit) async {
    final dao = ref.read(habitDaoProvider);
    final today = AppDateUtils.today();
    await dao.deleteLog(habit.id, today);
    ref.invalidate(habitLogsProvider(habit.id));
    ref.invalidate(habitLogsByDateProvider(today));
    ref.invalidate(habitStatsProvider(habit.id));
  }
}

// ──────────────────── Filter menu ────────────────────────────────────────────

class _FilterMenuButton extends StatelessWidget {
  const _FilterMenuButton({
    required this.current,
    required this.onSelected,
  });

  final _HabitFilter current;
  final void Function(_HabitFilter) onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_HabitFilter>(
      icon: const Icon(Icons.filter_list_rounded),
      tooltip: 'Filter',
      initialValue: current,
      onSelected: onSelected,
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: _HabitFilter.all,
          child: Text('All Habits'),
        ),
        PopupMenuItem(
          value: _HabitFilter.dueToday,
          child: Text('Due Today'),
        ),
        PopupMenuDivider(),
        PopupMenuItem(
          value: _HabitFilter.daily,
          child: Text('Daily'),
        ),
        PopupMenuItem(
          value: _HabitFilter.weekly,
          child: Text('Weekly'),
        ),
        PopupMenuItem(
          value: _HabitFilter.monthly,
          child: Text('Monthly'),
        ),
      ],
    );
  }
}

// ──────────────────── List ────────────────────────────────────────────────────

class _HabitList extends ConsumerWidget {
  const _HabitList({
    required this.habits,
    required this.onNavigate,
    required this.onMarkDone,
    required this.onUndoMark,
  });

  final List<Habit> habits;
  final void Function(Habit) onNavigate;
  final Future<void> Function(Habit) onMarkDone;
  final Future<void> Function(Habit) onUndoMark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 96),
      itemCount: habits.length,
      itemBuilder: (context, index) {
        final habit = habits[index];
        return _HabitCardWrapper(
          habit: habit,
          onNavigate: onNavigate,
          onMarkDone: onMarkDone,
          onUndoMark: onUndoMark,
        );
      },
    );
  }
}

// ──────────────────── Grid ────────────────────────────────────────────────────

class _HabitGrid extends ConsumerWidget {
  const _HabitGrid({
    required this.habits,
    required this.onNavigate,
    required this.onMarkDone,
    required this.onUndoMark,
  });

  final List<Habit> habits;
  final void Function(Habit) onNavigate;
  final Future<void> Function(Habit) onMarkDone;
  final Future<void> Function(Habit) onUndoMark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.1,
      ),
      itemCount: habits.length,
      itemBuilder: (context, index) {
        final habit = habits[index];
        return _HabitCardWrapper(
          habit: habit,
          onNavigate: onNavigate,
          onMarkDone: onMarkDone,
          onUndoMark: onUndoMark,
          inGrid: true,
        );
      },
    );
  }
}

// ──────────────────── Card wrapper with providers ────────────────────────────

class _HabitCardWrapper extends ConsumerWidget {
  const _HabitCardWrapper({
    required this.habit,
    required this.onNavigate,
    required this.onMarkDone,
    required this.onUndoMark,
    this.inGrid = false,
  });

  final Habit habit;
  final void Function(Habit) onNavigate;
  final Future<void> Function(Habit) onMarkDone;
  final Future<void> Function(Habit) onUndoMark;
  final bool inGrid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(habitStatsProvider(habit.id));
    final today = AppDateUtils.today();
    final todayLogsAsync = ref.watch(habitLogsByDateProvider(today));

    return statsAsync.when(
      loading: () => const _CardSkeleton(),
      error: (_, __) => const SizedBox.shrink(),
      data: (stats) {
        final todayLog = todayLogsAsync.maybeWhen(
          data: (logs) => logs
              .where((l) => l.habitId == habit.id)
              .firstOrNull,
          orElse: () => null,
        );

        final card = HabitCard(
          habit: habit,
          stats: stats,
          todayLog: todayLog,
          onTap: () => onNavigate(habit),
          onMarkDone: () => onMarkDone(habit),
          onUndoMark: () => onUndoMark(habit),
        );

        if (inGrid) return card;

        // In list mode, remove card's own horizontal margin so we can control
        // it from ListView padding
        return card;
      },
    );
  }
}

// ──────────────────── Skeleton ────────────────────────────────────────────────

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────── Empty state ────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.filter,
    required this.onCreateTap,
  });

  final _HabitFilter filter;
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isFiltered = filter != _HabitFilter.all;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFiltered
                  ? Icons.filter_list_off_rounded
                  : Icons.self_improvement_rounded,
              size: 80,
              color: cs.primary.withOpacity(0.25),
            ),
            const SizedBox(height: 20),
            Text(
              isFiltered
                  ? 'No habits match this filter'
                  : 'No habits yet',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              isFiltered
                  ? 'Try a different filter, or create a new habit.'
                  : 'Start building healthy routines.\nTap the button below to create your first habit.',
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurface.withOpacity(0.55)),
            ),
            if (!isFiltered) ...[
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: onCreateTap,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Habit'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
