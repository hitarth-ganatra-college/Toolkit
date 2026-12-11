import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../models/task.dart';

/// A Material 3 list tile for a [Task] with Slidable edit/delete actions,
/// priority color indicator, completion toggle, due-time chip, and group chip.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.groupName,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  /// Optional group name shown as a chip when [task.groupId] is set.
  final String? groupName;

  // ── Priority ──────────────────────────────────────────────────────────────

  Color _priorityColor(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppTheme.priorityColor(task.priority.index, cs);
  }

  String _priorityLabel() {
    switch (task.priority) {
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Med';
      case TaskPriority.low:
        return 'Low';
    }
  }

  // ── Confirm delete ────────────────────────────────────────────────────────

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Delete "${task.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final priorityColor = _priorityColor(context);
    final isDone = task.isCompleted;

    final isOverdue = task.isOverdue;

    return Slidable(
      key: ValueKey(task.id),
      startActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: AppTheme.seedColor,
            foregroundColor: Colors.white,
            icon: Icons.edit_rounded,
            label: 'Edit',
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: _confirmDelete,
            backgroundColor: AppTheme.errorRed,
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Delete',
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
        decoration: BoxDecoration(
          color: isOverdue
              ? AppTheme.errorRed.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isOverdue
              ? Border.all(color: AppTheme.errorRed, width: 1.5)
              : null,
        ),
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── Priority color bar ────────────────────────────────────────
                Container(
                  width: 4,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isOverdue
                        ? AppTheme.errorRed
                        : isDone
                            ? cs.outlineVariant
                            : priorityColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),

                // ── Checkbox ──────────────────────────────────────────────────
                Checkbox(
                  value: isDone,
                  onChanged: (_) => onToggle(),
                  activeColor: isOverdue ? AppTheme.errorRed : cs.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),

                // ── Content ───────────────────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title
                        Text(
                          task.title,
                          style: textTheme.bodyLarge?.copyWith(
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            decorationColor: cs.onSurface.withValues(alpha: 0.4),
                            color: isDone
                                ? cs.onSurface.withValues(alpha: 0.4)
                                : isOverdue
                                    ? AppTheme.errorRed
                                    : cs.onSurface,
                            fontWeight: isOverdue
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                      // Description (if any)
                      if (task.description != null &&
                          task.description!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          task.description!,
                          style: textTheme.bodySmall?.copyWith(
                            color: cs.onSurface.withOpacity(isDone ? 0.3 : 0.6),
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            decorationColor: cs.onSurface.withOpacity(0.3),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // Chips row
                      if (task.dueTime != null ||
                          (task.dueDate != null) ||
                          (groupName != null && task.groupId != null)) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            // Due date chip
                            if (task.dueDate != null)
                              _DueChip(
                                label: AppDateUtils.relativeDayLabel(
                                    task.dueDate!),
                                icon: Icons.calendar_today_rounded,
                                isOverdue: !isDone && isOverdue,
                                isDone: isDone,
                              ),
                            // Due time chip
                            if (task.dueTime != null)
                              _DueChip(
                                label: AppDateUtils.formatTimeString(
                                    task.dueTime!),
                                icon: Icons.access_time_rounded,
                                isOverdue: false,
                                isDone: isDone,
                              ),
                            // Group chip
                            if (groupName != null && task.groupId != null)
                              _GroupChip(
                                name: groupName!,
                                isDone: isDone,
                              ),
                            // Priority label chip (small)
                            _PriorityChip(
                              label: _priorityLabel(),
                              color: priorityColor,
                              isDone: isDone,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // ── Edit icon button ──────────────────────────────────────────
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.chevron_right_rounded),
                iconSize: 20,
                color: cs.onSurface.withOpacity(0.3),
                splashRadius: 18,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  }
}

// ── Internal chip widgets ─────────────────────────────────────────────────────

class _DueChip extends StatelessWidget {
  const _DueChip({
    required this.label,
    required this.icon,
    required this.isOverdue,
    required this.isDone,
  });

  final String label;
  final IconData icon;
  final bool isOverdue;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = isDone
        ? cs.onSurface.withOpacity(0.3)
        : isOverdue
            ? AppTheme.errorRed
            : cs.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({required this.name, required this.isDone});

  final String name;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withOpacity(isDone ? 0.4 : 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        name,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isDone
                  ? cs.onSecondaryContainer.withOpacity(0.4)
                  : cs.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _PriorityChip extends StatelessWidget {
  const _PriorityChip({
    required this.label,
    required this.color,
    required this.isDone,
  });

  final String label;
  final Color color;
  final bool isDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(isDone ? 0.08 : 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color.withOpacity(isDone ? 0.4 : 1.0),
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
