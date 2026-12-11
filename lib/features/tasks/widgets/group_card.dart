import 'package:flutter/material.dart';

import '../../../models/task_group.dart';

/// Material 3 card for a [TaskGroup] showing icon, name, task counts,
/// and a linear progress indicator. Supports tap, long-press popup menu.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.group,
    required this.taskCount,
    required this.completedCount,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TaskGroup group;
  final int taskCount;
  final int completedCount;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = group.color;
    final progress =
        taskCount == 0 ? 0.0 : (completedCount / taskCount).clamp(0.0, 1.0);
    final remaining = taskCount - completedCount;

    return Card(
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _showPopupMenu(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // ── Colored icon circle ───────────────────────────────────────
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  group.icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // ── Text content ─────────────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Group name
                    Text(
                      group.name,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Subtitle: "N tasks · M done"
                    Text(
                      taskCount == 0
                          ? 'No tasks'
                          : '$taskCount task${taskCount == 1 ? '' : 's'}'
                              ' · $completedCount done',
                      style: textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Progress indicator
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: color.withOpacity(0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // ── Right side: remaining + chevron ──────────────────────────
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (taskCount > 0) ...[
                    Text(
                      remaining == 0 ? '✓' : '$remaining',
                      style: textTheme.titleMedium?.copyWith(
                        color: remaining == 0 ? color : cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      remaining == 0 ? 'Done' : 'left',
                      style: textTheme.labelSmall?.copyWith(
                        color: cs.onSurface.withOpacity(0.5),
                      ),
                    ),
                  ] else
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.onSurface.withOpacity(0.3),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPopupMenu(BuildContext context) async {
    // Compute position from the card's render box center
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx + size.width / 2,
        offset.dy + size.height / 2,
        offset.dx + size.width,
        offset.dy + size.height,
      ),
      items: const [
        PopupMenuItem(value: 'edit', child: _MenuItemEdit()),
        PopupMenuItem(value: 'delete', child: _MenuItemDelete()),
      ],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    if (result == 'edit') {
      onEdit();
    } else if (result == 'delete') {
      onDelete();
    }
  }
}

class _MenuItemEdit extends StatelessWidget {
  const _MenuItemEdit();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Icon(Icons.edit_rounded, size: 18),
        SizedBox(width: 10),
        Text('Edit'),
      ],
    );
  }
}

class _MenuItemDelete extends StatelessWidget {
  const _MenuItemDelete();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.delete_rounded, size: 18, color: Theme.of(context).colorScheme.error),
        const SizedBox(width: 10),
        Text(
          'Delete',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ],
    );
  }
}
