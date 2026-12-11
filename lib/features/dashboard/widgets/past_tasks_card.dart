import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../models/task.dart';
import '../../../providers/task_provider.dart';

/// Card showing overdue or past-missed incomplete tasks.
class PastTasksCard extends ConsumerWidget {
  const PastTasksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pastAsync = ref.watch(pastTasksProvider);

    return pastAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (tasks) {
        if (tasks.isEmpty) return const SizedBox.shrink();

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: AppTheme.errorRed.withValues(alpha: 0.35),
              width: 1.2,
            ),
          ),
          color: AppTheme.errorRed.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ─────────────────────────────────────────────
                Row(
                  children: [
                    const Icon(
                      Icons.history_rounded,
                      size: 20,
                      color: AppTheme.errorRed,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'PAST & MISSED TASKS',
                      style: theme.textTheme.titleSmall?.copyWith(
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.errorRed,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${tasks.length} missed',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppTheme.errorRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Tasks list ─────────────────────────────────────────
                ...tasks.take(5).map((task) => _PastTaskRow(task: task)),

                if (tasks.length > 5) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => context.push('/tasks'),
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: Text('View all ${tasks.length} missed tasks'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.errorRed,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PastTaskRow extends ConsumerWidget {
  const _PastTaskRow({required this.task});
  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final dueLabel = task.dueDate != null
        ? AppDateUtils.relativeDayLabel(task.dueDate!)
        : 'Past';
    final timeLabel = task.dueTime != null
        ? AppDateUtils.formatTimeString(task.dueTime!)
        : '';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.errorRed.withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.push('/tasks/edit/${task.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          child: Row(
            children: [
              // Checkbox to mark completed
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: task.isCompleted,
                  activeColor: AppTheme.errorRed,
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
              const SizedBox(width: 10),

              // Title
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.errorRed,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$dueLabel${timeLabel.isNotEmpty ? ' · $timeLabel' : ''}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppTheme.errorRed.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),
              const Icon(
                Icons.warning_amber_rounded,
                color: AppTheme.errorRed,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
