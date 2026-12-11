import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../models/task.dart';
import '../../../providers/task_provider.dart';

/// Dashboard card showing today's tasks with checkbox interaction.
class TodaysTasksCard extends ConsumerStatefulWidget {
  const TodaysTasksCard({super.key});

  @override
  ConsumerState<TodaysTasksCard> createState() => _TodaysTasksCardState();
}

class _TodaysTasksCardState extends ConsumerState<TodaysTasksCard> {
  static const _maxVisible = 5;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final today = AppDateUtils.today();
    final tasksAsync = ref.watch(tasksByDateProvider(today));
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            tasksAsync.when(
              data: (tasks) => _Header(tasks: tasks),
              loading: () => const _Header(tasks: []),
              error: (_, __) => const _Header(tasks: []),
            ),

            const SizedBox(height: 12),

            // Task list
            tasksAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => _ErrorState(error: e),
              data: (tasks) {
                if (tasks.isEmpty) {
                  return const _EmptyState();
                }

                final visible = _expanded || tasks.length <= _maxVisible
                    ? tasks
                    : tasks.sublist(0, _maxVisible);
                final hiddenCount = tasks.length - _maxVisible;

                return Column(
                  children: [
                    ...visible.map((t) => _TaskRow(task: t)),

                    // "+ N more" toggle
                    if (!_expanded && hiddenCount > 0) ...[
                      const SizedBox(height: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => _expanded = true),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 4),
                          child: Row(
                            children: [
                              Icon(Icons.expand_more,
                                  size: 18, color: cs.primary),
                              const SizedBox(width: 4),
                              Text(
                                '+ $hiddenCount more',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),

            const SizedBox(height: 8),
            const Divider(),

            // See all button
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => context.push('/tasks'),
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('See all'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final done = tasks.where((t) => t.isCompleted).length;
    final total = tasks.length;

    return Row(
      children: [
        const Icon(Icons.checklist_rounded, size: 20),
        const SizedBox(width: 8),
        Text(
          "TODAY'S TASKS",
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
              color: done == total ? AppTheme.seedColor : cs.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$done / $total',
              style: theme.textTheme.labelSmall?.copyWith(
                color:
                    done == total ? Colors.white : cs.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

// ── Task row ──────────────────────────────────────────────────────────────────

class _TaskRow extends ConsumerWidget {
  const _TaskRow({required this.task});
  final Task task;

  static Color _priorityColor(TaskPriority p, ColorScheme cs) {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dotColor = _priorityColor(task.priority, cs);

    final isOverdue = task.isOverdue;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color: isOverdue
            ? AppTheme.errorRed.withValues(alpha: 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isOverdue
            ? Border.all(color: AppTheme.errorRed, width: 1.5)
            : null,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push('/tasks/edit/${task.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Row(
            children: [
              // Priority dot
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: isOverdue ? AppTheme.errorRed : dotColor,
                  shape: BoxShape.circle,
                ),
              ),

              // Checkbox
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: task.isCompleted,
                  activeColor: isOverdue ? AppTheme.errorRed : null,
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (v) async {
                    await ref
                        .read(taskProvider.notifier)
                        .toggleComplete(task.id, v ?? false);
                  },
                ),
              ),
              const SizedBox(width: 8),

              // Title
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        decoration:
                            task.isCompleted ? TextDecoration.lineThrough : null,
                        color: task.isCompleted
                            ? cs.onSurfaceVariant
                            : isOverdue
                                ? AppTheme.errorRed
                                : cs.onSurface,
                        fontWeight: isOverdue ? FontWeight.w700 : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isOverdue) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Past due',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppTheme.errorRed,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Due time chip
              if (task.dueTime != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isOverdue
                        ? AppTheme.errorRed.withValues(alpha: 0.15)
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                    border: isOverdue
                        ? Border.all(color: AppTheme.errorRed.withValues(alpha: 0.5))
                        : null,
                  ),
                  child: Text(
                    AppDateUtils.formatTimeString(task.dueTime!),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isOverdue ? AppTheme.errorRed : cs.onSurfaceVariant,
                      fontWeight: isOverdue ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty / Error states ───────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(Icons.task_alt_rounded, size: 40, color: cs.outlineVariant),
          const SizedBox(height: 8),
          Text(
            'No tasks today — enjoy your day!',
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        'Failed to load tasks: $error',
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
