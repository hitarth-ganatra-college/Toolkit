import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';

import '../../../models/habit.dart';
import '../../../models/habit_log.dart';
import '../../../providers/habit_provider.dart';
import 'streak_badge.dart';

/// Compact card displayed in the habits list or grid.
///
/// Shows:
/// - Colored icon circle + habit name + streak badge
/// - Optional goal progress bar (if goalType != none)
/// - "⚠ X failed" warning if applicable
/// - Today's status chip
/// - Round action button to mark done or undo
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.stats,
    required this.todayLog,
    required this.onTap,
    required this.onMarkDone,
    required this.onUndoMark,
  });

  final Habit habit;
  final HabitStats stats;
  final HabitLog? todayLog;
  final VoidCallback onTap;
  final VoidCallback onMarkDone;
  final VoidCallback onUndoMark;

  bool get _isDone => todayLog?.status == HabitLogStatus.completed;
  bool get _isSkipped => todayLog?.status == HabitLogStatus.skipped;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final habitColor = habit.color;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row ──────────────────────────────────────────────
              Row(
                children: [
                  // Icon circle
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: habitColor.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      habit.icon,
                      color: habitColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Name
                  Expanded(
                    child: Text(
                      habit.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: cs.onSurface,
                          ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Streak badge
                  StreakBadge(streak: stats.currentStreak),
                ],
              ),

              // ── Goal progress ────────────────────────────────────────────
              if (habit.goalType != HabitGoalType.none &&
                  stats.goalTarget > 0) ...[
                const SizedBox(height: 12),
                _GoalProgressSection(
                  habit: habit,
                  stats: stats,
                  habitColor: habitColor,
                  cs: cs,
                ),
              ],

              // ── Failed warning ──────────────────────────────────────────
              if (stats.totalFailed > 0) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.warning_rounded,
                        size: 13, color: cs.error),
                    const SizedBox(width: 3),
                    Text(
                      '${stats.totalFailed} failed',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 10),

              // ── Bottom row: status + action button ───────────────────────
              Row(
                children: [
                  _StatusChip(
                    isDone: _isDone,
                    isSkipped: _isSkipped,
                    cs: cs,
                  ),
                  const Spacer(),
                  _ActionButton(
                    isDone: _isDone,
                    habitColor: habitColor,
                    onMarkDone: onMarkDone,
                    onUndoMark: onUndoMark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _GoalProgressSection extends StatelessWidget {
  const _GoalProgressSection({
    required this.habit,
    required this.stats,
    required this.habitColor,
    required this.cs,
  });

  final Habit habit;
  final HabitStats stats;
  final Color habitColor;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    final completed = stats.totalCompleted;
    final goal = stats.goalTarget;
    final percent = goal > 0 ? (completed / goal).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearPercentIndicator(
          padding: EdgeInsets.zero,
          lineHeight: 7,
          percent: percent,
          backgroundColor: cs.surfaceContainerHighest,
          progressColor: habitColor,
          barRadius: const Radius.circular(4),
          animation: true,
          animationDuration: 600,
        ),
        const SizedBox(height: 4),
        Text(
          '$completed / $goal days',
          style: TextStyle(
            fontSize: 11,
            color: cs.onSurface.withOpacity(0.6),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.isDone,
    required this.isSkipped,
    required this.cs,
  });

  final bool isDone;
  final bool isSkipped;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    if (isDone) {
      return _chip(
        label: 'Done',
        icon: Icons.check_circle_rounded,
        color: const Color(0xFF43A047),
        labelColor: Colors.white,
      );
    }
    if (isSkipped) {
      return _chip(
        label: 'Skipped',
        icon: Icons.skip_next_rounded,
        color: cs.surfaceContainerHighest,
        labelColor: cs.onSurface.withOpacity(0.55),
      );
    }
    return _chip(
      label: 'Pending',
      icon: Icons.radio_button_unchecked_rounded,
      color: cs.surfaceContainerHighest,
      labelColor: cs.onSurface.withOpacity(0.55),
    );
  }

  Widget _chip({
    required String label,
    required IconData icon,
    required Color color,
    required Color labelColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: labelColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: labelColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.isDone,
    required this.habitColor,
    required this.onMarkDone,
    required this.onUndoMark,
  });

  final bool isDone;
  final Color habitColor;
  final VoidCallback onMarkDone;
  final VoidCallback onUndoMark;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, anim) =>
          ScaleTransition(scale: anim, child: child),
      child: isDone
          ? _roundButton(
              key: const ValueKey('undo'),
              icon: Icons.undo_rounded,
              color: Colors.grey.shade400,
              onTap: onUndoMark,
            )
          : _roundButton(
              key: const ValueKey('check'),
              icon: Icons.check_rounded,
              color: habitColor,
              onTap: onMarkDone,
            ),
    );
  }

  Widget _roundButton({
    required Key key,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      key: key,
      color: color,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 36,
          height: 36,
          child: Icon(Icons.check_rounded, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}
