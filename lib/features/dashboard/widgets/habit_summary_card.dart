import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/database/dao/habit_dao.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../models/habit.dart';
import '../../../models/habit_log.dart';
import '../../../providers/habit_provider.dart';

/// Dashboard card showing today's habits with quick-complete toggle.
class HabitSummaryCard extends ConsumerWidget {
  const HabitSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = AppDateUtils.today();
    final habitsAsync = ref.watch(habitsForDateProvider(today));
    final logsAsync = ref.watch(habitLogsByDateProvider(today));
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            habitsAsync.when(
              data: (habits) => logsAsync.when(
                data: (logs) => _Header(habits: habits, logs: logs),
                loading: () => const _Header(habits: [], logs: []),
                error: (_, __) => const _Header(habits: [], logs: []),
              ),
              loading: () => const _Header(habits: [], logs: []),
              error: (_, __) => const _Header(habits: [], logs: []),
            ),

            const SizedBox(height: 12),

            // Content
            habitsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Error: $e',
                    style: TextStyle(
                        color: theme.colorScheme.error)),
              ),
              data: (habits) {
                if (habits.isEmpty) return const _EmptyState();
                return logsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (logs) => Column(
                    children: habits.map((h) {
                      final log = logs
                          .where((l) => l.habitId == h.id)
                          .firstOrNull;
                      return _HabitRow(
                        habit: h,
                        log: log,
                        today: today,
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.habits, required this.logs});
  final List<Habit> habits;
  final List<HabitLog> logs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final done = logs.where((l) => l.isCompleted).length;
    final total = habits.length;

    return Row(
      children: [
        const Icon(Icons.bolt_rounded, size: 20),
        const SizedBox(width: 8),
        Text(
          "TODAY'S HABITS",
          style: theme.textTheme.titleSmall?.copyWith(
            letterSpacing: 0.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        if (total > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: done == total && total > 0
                  ? AppTheme.seedColor
                  : cs.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$done / $total',
              style: theme.textTheme.labelSmall?.copyWith(
                color: done == total && total > 0
                    ? Colors.white
                    : cs.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

// ── Habit row ─────────────────────────────────────────────────────────────────

class _HabitRow extends ConsumerWidget {
  const _HabitRow({
    required this.habit,
    required this.log,
    required this.today,
  });

  final Habit habit;
  final HabitLog? log;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final statsAsync = ref.watch(habitStatsProvider(habit.id));
    final isCompleted = log?.isCompleted ?? false;
    final isFailed = log?.isFailed ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Color indicator + icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: habit.color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(habit.icon, size: 20, color: habit.color),
          ),
          const SizedBox(width: 10),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        habit.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: isCompleted
                              ? cs.onSurfaceVariant
                              : cs.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // 🔥 Streak badge
                    statsAsync.maybeWhen(
                      data: (stats) => stats.currentStreak > 0
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppTheme.warningAmber.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '🔥 ${stats.currentStreak}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppTheme.warningAmber,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                      orElse: () => const SizedBox.shrink(),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                // Progress info row
                statsAsync.maybeWhen(
                  data: (stats) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Progress bar (only when there's a goal)
                      if (stats.goalTarget > 0) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: stats.goalTarget > 0
                                ? (stats.totalCompleted / stats.goalTarget)
                                    .clamp(0.0, 1.0)
                                : 0,
                            backgroundColor: cs.surfaceContainerHighest,
                            color: habit.color,
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              '${stats.totalCompleted} / ${stats.goalTarget} days'
                              ' · ${stats.remainingDays} left',
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                            if (stats.totalFailed > 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                '⚠ ${stats.totalFailed} failed',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppTheme.errorRed,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ] else ...[
                        // No goal — just show failed count if any
                        if (stats.totalFailed > 0)
                          Text(
                            '⚠ ${stats.totalFailed} failed',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppTheme.errorRed,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ],
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Check / undo button
          _CheckButton(
            isCompleted: isCompleted,
            isFailed: isFailed,
            color: habit.color,
            onTap: () async {
              await _toggleLog(ref, isCompleted);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _toggleLog(WidgetRef ref, bool isCompleted) async {
    final dao = HabitDao(DatabaseHelper.instance);
    if (isCompleted) {
      // Undo: delete the log
      await dao.deleteLog(habit.id, today);
    } else {
      await dao.upsertLog(HabitLog.create(
        habitId: habit.id,
        date: today,
        status: HabitLogStatus.completed,
      ));
    }
    // Invalidate providers so UI updates
    ref.invalidate(habitLogsByDateProvider(today));
    ref.invalidate(habitStatsProvider(habit.id));
  }
}

// ── Check button ──────────────────────────────────────────────────────────────

class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.isCompleted,
    required this.isFailed,
    required this.color,
    required this.onTap,
  });

  final bool isCompleted;
  final bool isFailed;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: isCompleted ? color : Colors.transparent,
          border: Border.all(
            color: isCompleted ? color : color.withOpacity(0.5),
            width: 2,
          ),
          shape: BoxShape.circle,
        ),
        child: isCompleted
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : null,
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(Icons.self_improvement_rounded,
              size: 40, color: cs.outlineVariant),
          const SizedBox(height: 8),
          Text(
            'No habits scheduled today.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
