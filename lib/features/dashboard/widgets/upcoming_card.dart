import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../models/task.dart';
import '../../../providers/task_provider.dart';

/// Dashboard card that lists upcoming tasks (next 7 days), grouped by date.
class UpcomingCard extends ConsumerWidget {
  const UpcomingCard({super.key});

  static const _maxEntries = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcomingAsync = ref.watch(upcomingTasksProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(Icons.upcoming_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  'UPCOMING',
                  style: theme.textTheme.titleSmall?.copyWith(
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Content
            upcomingAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Error: $e',
                    style: TextStyle(color: cs.error)),
              ),
              data: (tasks) {
                // Filter out completed tasks
                final pending =
                    tasks.where((t) => !t.isCompleted).toList();

                if (pending.isEmpty) {
                  return _EmptyState();
                }

                // Group by date
                final Map<String, List<Task>> grouped = {};
                for (final task in pending) {
                  if (task.dueDate == null) continue;
                  final label =
                      AppDateUtils.relativeDayLabel(task.dueDate!);
                  grouped.putIfAbsent(label, () => []).add(task);
                }

                if (grouped.isEmpty) return _EmptyState();

                // Flatten with group headers, capped at _maxEntries
                final List<Widget> rows = [];
                int count = 0;

                for (final entry in grouped.entries) {
                  if (count >= _maxEntries) break;

                  rows.add(_DateHeader(label: entry.key));

                  for (final task in entry.value) {
                    if (count >= _maxEntries) break;
                    rows.add(_UpcomingTaskRow(task: task));
                    count++;
                  }
                }

                if (count >= _maxEntries && pending.length > _maxEntries) {
                  rows.add(Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '+ ${pending.length - _maxEntries} more…',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ));
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: rows,
                );
              },
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

// ── Date group header ─────────────────────────────────────────────────────────

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: cs.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ── Upcoming task row ─────────────────────────────────────────────────────────

class _UpcomingTaskRow extends StatelessWidget {
  const _UpcomingTaskRow({required this.task});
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final borderColor = _priorityColor(task.priority, cs);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => context.push('/tasks/edit/${task.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: borderColor, width: 3),
          ),
          color: cs.surfaceContainerLowest,
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(8),
            bottomRight: Radius.circular(8),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (task.dueTime != null) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  AppDateUtils.formatTimeString(task.dueTime!),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(Icons.event_available_rounded,
              size: 40, color: cs.outlineVariant),
          const SizedBox(height: 8),
          Text(
            'Nothing coming up — all clear!',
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
