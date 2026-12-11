import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../models/task_group.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import 'widgets/group_card.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Preset icons available in the group creation/edit dialog.
// ─────────────────────────────────────────────────────────────────────────────

const _kGroupIcons = <IconData>[
  Icons.folder_rounded,
  Icons.work_outline_rounded,
  Icons.person_outline_rounded,
  Icons.home_outlined,
  Icons.school_outlined,
  Icons.fitness_center_rounded,
  Icons.shopping_cart_outlined,
  Icons.local_hospital_outlined,
  Icons.attach_money_rounded,
  Icons.directions_car_outlined,
  Icons.flight_rounded,
  Icons.restaurant_outlined,
  Icons.music_note_rounded,
  Icons.sports_soccer_rounded,
  Icons.computer_rounded,
  Icons.book_outlined,
  Icons.star_outline_rounded,
  Icons.favorite_outline_rounded,
  Icons.lightbulb_outline_rounded,
  Icons.build_outlined,
];

// ─────────────────────────────────────────────────────────────────────────────
// TasksScreen
// ─────────────────────────────────────────────────────────────────────────────

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(groupProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'New task',
            onPressed: () => context.push('/tasks/new'),
          ),
        ],
      ),
      body: groupsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (groups) {
          if (groups.isEmpty) {
            return _EmptyGroupsState(
              onAddGroup: () => _showGroupDialog(context, ref),
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 100),
            itemCount: groups.length,
            onReorder: (oldIndex, newIndex) {
              if (newIndex > oldIndex) newIndex--;
              final reordered = List<TaskGroup>.from(groups);
              final item = reordered.removeAt(oldIndex);
              reordered.insert(newIndex, item);
              ref
                  .read(groupProvider.notifier)
                  .reorder(reordered.map((g) => g.id).toList());
            },
            proxyDecorator: (child, index, animation) => Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(16),
              child: child,
            ),
            itemBuilder: (context, index) {
              final group = groups[index];
              return _GroupCardLoader(
                key: ValueKey(group.id),
                group: group,
                ref: ref,
                onTap: () => context.push('/tasks/group/${group.id}'),
                onEdit: () => _showGroupDialog(context, ref, existing: group),
                onDelete: () => _confirmDeleteGroup(context, ref, group),
              );
            },
          );
        },
      ),
      floatingActionButton: _TasksFab(
        onNewTask: () => context.push('/tasks/new'),
        onNewGroup: () => _showGroupDialog(context, ref),
      ),
    );
  }

  // ── Group dialog ─────────────────────────────────────────────────────────

  Future<void> _showGroupDialog(
    BuildContext context,
    WidgetRef ref, {
    TaskGroup? existing,
  }) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _GroupDialog(
        existing: existing,
        onSave: (name, color, icon) async {
          if (existing == null) {
            final groups =
                ref.read(groupProvider).valueOrNull ?? [];
            final newGroup = TaskGroup.create(
              name: name,
              color: color,
              icon: icon,
              sortOrder: groups.length,
            );
            await ref.read(groupProvider.notifier).add(newGroup);
          } else {
            final updated = existing.copyWith(
              name: name,
              colorValue: color.value,
              iconCodePoint: icon.codePoint,
            );
            await ref.read(groupProvider.notifier).updateGroup(updated);
          }
        },
      ),
    );
  }

  // ── Delete confirm ────────────────────────────────────────────────────────

  Future<void> _confirmDeleteGroup(
    BuildContext context,
    WidgetRef ref,
    TaskGroup group,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Group'),
        content: Text(
          'Delete "${group.name}"? All tasks in this group will also be deleted.',
        ),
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
    if (confirmed == true) {
      await ref.read(groupProvider.notifier).delete(group.id);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _GroupCardLoader — loads task counts via FutureProvider.family
// ─────────────────────────────────────────────────────────────────────────────

class _GroupCardLoader extends ConsumerWidget {
  const _GroupCardLoader({
    super.key,
    required this.group,
    required this.ref,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TaskGroup group;
  final WidgetRef ref;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef consumerRef) {
    final tasksAsync = consumerRef.watch(tasksByGroupProvider(group.id));

    return tasksAsync.when(
      loading: () => GroupCard(
        group: group,
        taskCount: 0,
        completedCount: 0,
        onTap: onTap,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
      error: (_, __) => GroupCard(
        group: group,
        taskCount: 0,
        completedCount: 0,
        onTap: onTap,
        onEdit: onEdit,
        onDelete: onDelete,
      ),
      data: (tasks) {
        final total = tasks.length;
        final done = tasks.where((t) => t.isCompleted).length;
        return GroupCard(
          group: group,
          taskCount: total,
          completedCount: done,
          onTap: onTap,
          onEdit: onEdit,
          onDelete: onDelete,
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _TasksFab — speed-dial style FAB with two actions
// ─────────────────────────────────────────────────────────────────────────────

class _TasksFab extends StatefulWidget {
  const _TasksFab({required this.onNewTask, required this.onNewGroup});

  final VoidCallback onNewTask;
  final VoidCallback onNewGroup;

  @override
  State<_TasksFab> createState() => _TasksFabState();
}

class _TasksFabState extends State<_TasksFab>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  late final AnimationController _ctrl;
  late final Animation<double> _rotateAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _rotateAnim = Tween<double>(begin: 0, end: 0.125).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
    _fadeAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _open = !_open);
    if (_open) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
  }

  void _action(VoidCallback cb) {
    _toggle();
    cb();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Sub-action: New Group
        FadeTransition(
          opacity: _fadeAnim,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'New Group',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton.small(
                    heroTag: 'fab_group',
                    onPressed: _open ? () => _action(widget.onNewGroup) : null,
                    backgroundColor: cs.secondaryContainer,
                    foregroundColor: cs.onSecondaryContainer,
                    child: const Icon(Icons.create_new_folder_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'New Task',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton.small(
                    heroTag: 'fab_task',
                    onPressed: _open ? () => _action(widget.onNewTask) : null,
                    backgroundColor: cs.primaryContainer,
                    foregroundColor: cs.onPrimaryContainer,
                    child: const Icon(Icons.add_task_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),

        // Main FAB
        RotationTransition(
          turns: _rotateAnim,
          child: FloatingActionButton(
            heroTag: 'fab_main',
            onPressed: _toggle,
            child: const Icon(Icons.add_rounded),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _EmptyGroupsState
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyGroupsState extends StatelessWidget {
  const _EmptyGroupsState({required this.onAddGroup});

  final VoidCallback onAddGroup;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.folder_open_rounded,
            size: 72,
            color: cs.onSurface.withOpacity(0.2),
          ),
          const SizedBox(height: 16),
          Text(
            'No groups yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: cs.onSurface.withOpacity(0.5),
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create a group to organize your tasks',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface.withOpacity(0.4),
                ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAddGroup,
            icon: const Icon(Icons.create_new_folder_rounded),
            label: const Text('New Group'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _GroupDialog — create/edit group with name, color, icon pickers
// ─────────────────────────────────────────────────────────────────────────────

class _GroupDialog extends StatefulWidget {
  const _GroupDialog({
    required this.onSave,
    this.existing,
  });

  final TaskGroup? existing;
  final Future<void> Function(String name, Color color, IconData icon) onSave;

  @override
  State<_GroupDialog> createState() => _GroupDialogState();
}

class _GroupDialogState extends State<_GroupDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late Color _selectedColor;
  late IconData _selectedIcon;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final g = widget.existing;
    _nameCtrl = TextEditingController(text: g?.name ?? '');
    _selectedColor = g?.color ?? AppTheme.presetColors.first;
    _selectedIcon = g?.icon ?? _kGroupIcons.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await widget.onSave(_nameCtrl.text.trim(), _selectedColor, _selectedIcon);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Group' : 'New Group'),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name field
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Group name',
                    hintText: 'e.g. Work, Personal…',
                  ),
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                const SizedBox(height: 20),

                // Color picker
                Text(
                  'Color',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppTheme.presetColors.map((color) {
                    final selected = _selectedColor.value == color.value;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(
                                  color: cs.onSurface,
                                  width: 3,
                                )
                              : null,
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: color.withOpacity(0.5),
                                    blurRadius: 6,
                                  )
                                ]
                              : null,
                        ),
                        child: selected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 16)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Icon picker
                Text(
                  'Icon',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kGroupIcons.map((icon) {
                    final selected =
                        _selectedIcon.codePoint == icon.codePoint;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedIcon = icon),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: selected
                              ? _selectedColor.withOpacity(0.2)
                              : cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                          border: selected
                              ? Border.all(
                                  color: _selectedColor, width: 2)
                              : null,
                        ),
                        child: Icon(
                          icon,
                          size: 22,
                          color: selected
                              ? _selectedColor
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}
