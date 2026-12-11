import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';

import '../../core/utils/app_date_utils.dart';
import '../../models/habit.dart';
import '../../models/habit_log.dart';
import '../../providers/habit_provider.dart';
import 'widgets/habit_calendar.dart';
import 'widgets/streak_badge.dart';

class HabitDetailScreen extends ConsumerWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitProvider);
    final statsAsync = ref.watch(habitStatsProvider(habitId));
    final logsAsync = ref.watch(habitLogsProvider(habitId));
    final today = AppDateUtils.today();
    final todayLogsAsync = ref.watch(habitLogsByDateProvider(today));

    return habitsAsync.when(
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Error: $e'))),
      data: (habits) {
        final habit = habits.where((h) => h.id == habitId).firstOrNull;
        if (habit == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Habit')),
            body: const Center(child: Text('Habit not found.')),
          );
        }

        final HabitStats? stats = statsAsync.valueOrNull;
        final todayLog = todayLogsAsync.maybeWhen(
          data: (logs) =>
              logs.where((l) => l.habitId == habitId).firstOrNull,
          orElse: () => null,
        );

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              _HabitDetailAppBar(
                habit: habit,
                onEdit: () => context.push('/habits/edit/$habitId'),
                onDelete: () => _confirmDelete(context, ref, habit),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Description ────────────────────────────────────────
                      if (habit.description != null &&
                          habit.description!.isNotEmpty) ...[
                        Text(
                          habit.description!,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.7),
                                  ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // ── Stats row ──────────────────────────────────────────
                      if (stats != null)
                        _StatsRow(habit: habit, stats: stats),

                      const SizedBox(height: 20),

                      // ── Goal progress ──────────────────────────────────────
                      if (stats != null &&
                          habit.goalType != HabitGoalType.none &&
                          stats.goalTarget > 0) ...[
                        _GoalProgressCard(habit: habit, stats: stats),
                        const SizedBox(height: 20),
                      ],

                      // ── Today's action ─────────────────────────────────────
                      _TodayActionCard(
                        habit: habit,
                        todayLog: todayLog,
                        onMarkDone: () =>
                            _markDone(context, ref, habit),
                        onUndo: () => _undoMark(context, ref, habit),
                      ),

                      const SizedBox(height: 24),

                      // ── Calendar heat-map ──────────────────────────────────
                      Text(
                        'Activity',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),

                      logsAsync.when(
                        loading: () => const Center(
                            child: CircularProgressIndicator()),
                        error: (e, _) => Text('Error: $e'),
                        data: (_) {
                          final logsByDate = stats?.logsByDate ?? {};
                          return HabitCalendarWidget(
                            habit: habit,
                            logsByDate: logsByDate,
                          );
                        },
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _markDone(
      BuildContext context, WidgetRef ref, Habit habit) async {
    final dao = ref.read(habitDaoProvider);
    final today = AppDateUtils.today();
    final log = HabitLog.create(
      habitId: habit.id,
      date: today,
      status: HabitLogStatus.completed,
    );
    await dao.upsertLog(log);
    ref.invalidate(habitLogsProvider(habit.id));
    ref.invalidate(habitLogsByDateProvider(today));
    ref.invalidate(habitStatsProvider(habit.id));
  }

  Future<void> _undoMark(
      BuildContext context, WidgetRef ref, Habit habit) async {
    final dao = ref.read(habitDaoProvider);
    final today = AppDateUtils.today();
    await dao.deleteLog(habit.id, today);
    ref.invalidate(habitLogsProvider(habit.id));
    ref.invalidate(habitLogsByDateProvider(today));
    ref.invalidate(habitStatsProvider(habit.id));
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Habit'),
        content: Text(
            'Are you sure you want to delete "${habit.name}"? This will remove all logs too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(habitProvider.notifier).delete(habit.id);
      if (context.mounted) context.pop();
    }
  }
}

// ──────────────────── SliverAppBar ───────────────────────────────────────────

class _HabitDetailAppBar extends StatelessWidget {
  const _HabitDetailAppBar({
    required this.habit,
    required this.onEdit,
    required this.onDelete,
  });

  final Habit habit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final habitColor = habit.color;

    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: habitColor,
      foregroundColor: _contrastColor(habitColor),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_rounded),
          tooltip: 'Edit',
          onPressed: onEdit,
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded),
          tooltip: 'Delete',
          onPressed: onDelete,
        ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: habitColor,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _contrastColor(habitColor).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      habit.icon,
                      color: _contrastColor(habitColor),
                      size: 34,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _frequencyLabel(habit),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        collapseMode: CollapseMode.parallax,
      ),
    );
  }

  String _frequencyLabel(Habit h) {
    switch (h.frequencyType) {
      case HabitFrequency.daily:
        return 'Every day';
      case HabitFrequency.weekly:
        final count = h.targetDaysPerWeek ?? h.scheduledDays.length;
        return '$count days/week';
      case HabitFrequency.monthly:
        final count = h.targetDaysPerMonth ?? h.scheduledDays.length;
        return '$count days/month';
    }
  }

  Color _contrastColor(Color bg) {
    return bg.computeLuminance() > 0.4 ? Colors.black87 : Colors.white;
  }
}

// ──────────────────── Stats row ───────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.habit, required this.stats});

  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatTile(
          label: 'Streak',
          value: '${stats.currentStreak}',
          icon: '🔥',
          highlight: stats.currentStreak > 0,
          iconWidget: StreakBadge(
              streak: stats.currentStreak, size: StreakBadgeSize.large),
        ),
        _StatTile(
          label: 'Longest',
          value: '${stats.longestStreak}',
          icon: '🏆',
        ),
        _StatTile(
          label: 'Completed',
          value: '${stats.totalCompleted}',
          icon: '✅',
          highlight: true,
        ),
        _StatTile(
          label: 'Failed',
          value: '${stats.totalFailed}',
          icon: '❌',
          highlight: stats.totalFailed > 0,
          isError: stats.totalFailed > 0,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
    this.isError = false,
    this.iconWidget,
  });

  final String label;
  final String value;
  final String icon;
  final bool highlight;
  final bool isError;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Color valueColor = isError
        ? cs.error
        : highlight
            ? cs.primary
            : cs.onSurface;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconWidget != null)
              iconWidget!
            else ...[
              Text(icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: cs.onSurface.withOpacity(0.6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────── Goal progress card ─────────────────────────────────────

class _GoalProgressCard extends StatelessWidget {
  const _GoalProgressCard({required this.habit, required this.stats});

  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final habitColor = habit.color;
    final completed = stats.totalCompleted;
    final goal = stats.goalTarget;
    final remaining = stats.remainingDays;
    final failed = stats.totalFailed;
    final percent = goal > 0 ? (completed / goal).clamp(0.0, 1.0) : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_rounded, color: habitColor, size: 18),
                const SizedBox(width: 6),
                Text(
                  habit.goalType == HabitGoalType.streak
                      ? 'Streak Goal'
                      : 'Total Days Goal',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearPercentIndicator(
              padding: EdgeInsets.zero,
              lineHeight: 12,
              percent: percent,
              backgroundColor: cs.surfaceContainerHighest,
              progressColor: habitColor,
              barRadius: const Radius.circular(6),
              animation: true,
              animationDuration: 800,
            ),
            const SizedBox(height: 10),
            Text(
              '$completed / $goal days completed · $remaining remaining',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.onSurface.withOpacity(0.7),
              ),
            ),
            if (failed > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: cs.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.warning_rounded,
                        size: 14, color: cs.error),
                    const SizedBox(width: 5),
                    Text(
                      '$failed days failed',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ──────────────────── Today's action card ────────────────────────────────────

class _TodayActionCard extends StatelessWidget {
  const _TodayActionCard({
    required this.habit,
    required this.todayLog,
    required this.onMarkDone,
    required this.onUndo,
  });

  final Habit habit;
  final HabitLog? todayLog;
  final VoidCallback onMarkDone;
  final VoidCallback onUndo;

  bool get _isDone => todayLog?.status == HabitLogStatus.completed;
  bool get _isSkipped => todayLog?.status == HabitLogStatus.skipped;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final habitColor = habit.color;

    String statusLabel;
    Color statusColor;
    if (_isDone) {
      statusLabel = '✓ Completed today';
      statusColor = const Color(0xFF43A047);
    } else if (_isSkipped) {
      statusLabel = 'Skipped today';
      statusColor = cs.onSurface.withOpacity(0.5);
    } else {
      statusLabel = 'Not logged yet';
      statusColor = cs.onSurface.withOpacity(0.5);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 13,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (_isDone)
              OutlinedButton.icon(
                onPressed: onUndo,
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Undo'),
              )
            else
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: habitColor,
                  foregroundColor: _contrastColor(habitColor),
                ),
                onPressed: onMarkDone,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Mark Done'),
              ),
          ],
        ),
      ),
    );
  }

  Color _contrastColor(Color bg) =>
      bg.computeLuminance() > 0.4 ? Colors.black87 : Colors.white;
}
