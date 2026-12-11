import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../models/task.dart';
import '../../models/task_group.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import 'widgets/task_tile.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Sort options
// ─────────────────────────────────────────────────────────────────────────────

enum _SortMode { manual, dueDate, priority, creation }

// ─────────────────────────────────────────────────────────────────────────────
// GroupDetailScreen
// ─────────────────────────────────────────────────────────────────────────────

class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  _SortMode _sortMode = _SortMode.manual;
  bool _completedExpanded = false;

  // ── Sorted tasks ──────────────────────────────────────────────────────────

  List<Task> _sorted(List<Task> tasks) {
    final active = tasks.where((t) => !t.isCompleted).toList();
    switch (_sortMode) {
      case _SortMode.manual:
        active.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      case _SortMode.dueDate:
        active.sort((a, b) {
          if (a.dueDate == null && b.dueDate == null) return 0;
          if (a.dueDate == null) return 1;
          if (b.dueDate == null) return -1;
          return a.dueDate!.compareTo(b.dueDate!);
        });
      case _SortMode.priority:
        active.sort(
            (a, b) => b.priority.index.compareTo(a.priority.index));
      case _SortMode.creation:
        active.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    return active;
  }

  List<Task> _completedTasks(List<Task> tasks) {
    final done = tasks.where((t) => t.isCompleted).toList();
    done.sort((a, b) => (b.completedAt ?? b.createdAt)
        .compareTo(a.completedAt ?? a.createdAt));
    return done;
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _toggleTask(Task task) async {
    await ref
        .read(taskProvider.notifier)
        .toggleComplete(task.id, !task.isCompleted);
  }

  Future<void> _deleteTask(BuildContext context, Task task) async {
    await ref.read(taskProvider.notifier).delete(task.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${task.title}" deleted'),
          action: SnackBarAction(
            label: 'Dismiss',
            onPressed: () {},
          ),
        ),
      );
    }
  }

  Future<void> _reorder(
      List<Task> active, int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final reordered = List<Task>.from(active);
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);
    await ref
        .read(taskProvider.notifier)
        .reorder(reordered.map((t) => t.id).toList());
  }

  // ── Group edit / delete ───────────────────────────────────────────────────

  Future<void> _editGroup(TaskGroup group) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _GroupEditDialog(
        group: group,
        onSave: (name, color, icon) async {
          final updated = group.copyWith(
            name: name,
            colorValue: color.value,
            iconCodePoint: icon.codePoint,
          );
          await ref.read(groupProvider.notifier).updateGroup(updated);
        },
      ),
    );
  }

  Future<void> _deleteGroup(TaskGroup group) async {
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
            style:
                FilledButton.styleFrom(backgroundColor: AppTheme.errorRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(groupProvider.notifier).delete(group.id);
      if (mounted) context.pop();
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final group = ref.watch(groupByIdProvider(widget.groupId));
    final tasksAsync = ref.watch(tasksByGroupProvider(widget.groupId));
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: tasksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tasks) {
          final active = _sorted(tasks);
          final done = _completedTasks(tasks);
          final groupColor = group?.color ?? AppTheme.seedColor;
          final groupName = group?.name ?? 'Group';
          final groupIcon = group?.icon ?? Icons.folder_rounded;

          return CustomScrollView(
            slivers: [
              // ── SliverAppBar with colored header ─────────────────────────
              SliverAppBar(
                expandedHeight: 140,
                floating: false,
                pinned: true,
                backgroundColor: groupColor,
                foregroundColor: Colors.white,
                iconTheme: const IconThemeData(color: Colors.white),
                actionsIconTheme:
                    const IconThemeData(color: Colors.white),
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsetsDirectional.only(
                      start: 56, bottom: 16),
                  title: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(groupIcon, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          groupName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          groupColor,
                          groupColor.withOpacity(0.7),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                actions: [
                  // Sort menu
                  PopupMenuButton<_SortMode>(
                    icon: const Icon(Icons.sort_rounded),
                    tooltip: 'Sort',
                    onSelected: (mode) =>
                        setState(() => _sortMode = mode),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    itemBuilder: (_) => [
                      _sortItem(
                          _SortMode.manual, Icons.drag_handle_rounded, 'Manual'),
                      _sortItem(_SortMode.dueDate,
                          Icons.calendar_today_rounded, 'Due Date'),
                      _sortItem(_SortMode.priority,
                          Icons.flag_rounded, 'Priority'),
                      _sortItem(_SortMode.creation,
                          Icons.access_time_rounded, 'Creation Date'),
                    ],
                  ),
                  // Edit group
                  if (group != null)
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit group',
                      onPressed: () => _editGroup(group),
                    ),
                  // Delete group
                  if (group != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      tooltip: 'Delete group',
                      onPressed: () => _deleteGroup(group),
                    ),
                ],
              ),

              // ── Task count header ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Text(
                        '${active.length} task${active.length == 1 ? '' : 's'} remaining',
                        style:
                            Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color:
                                      cs.onSurface.withOpacity(0.5),
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      const Spacer(),
                      Text(
                        _sortLabel(_sortMode),
                        style:
                            Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Active tasks ─────────────────────────────────────────────
              if (active.isEmpty && done.isEmpty)
                SliverFillRemaining(
                  child: _EmptyTasksState(
                    groupName: groupName,
                    onAdd: () => context.push(
                        '/tasks/new?groupId=${widget.groupId}'),
                  ),
                )
              else if (active.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    child: Text(
                      'All tasks completed! 🎉',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (_sortMode == _SortMode.manual)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  sliver: _ReorderableTaskList(
                    tasks: active,
                    groupName: groupName,
                    onToggle: _toggleTask,
                    onEdit: (t) =>
                        context.push('/tasks/edit/${t.id}'),
                    onDelete: (t) => _deleteTask(context, t),
                    onReorder: (o, n) => _reorder(active, o, n),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        final task = active[i];
                        return Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: 3),
                          child: Card(
                            margin: EdgeInsets.zero,
                            child: TaskTile(
                              task: task,
                              groupName: groupName,
                              onToggle: () => _toggleTask(task),
                              onEdit: () => context
                                  .push('/tasks/edit/${task.id}'),
                              onDelete: () =>
                                  _deleteTask(context, task),
                            ),
                          ),
                        );
                      },
                      childCount: active.length,
                    ),
                  ),
                ),

              // ── Completed tasks section ──────────────────────────────────
              if (done.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                      ),
                      child: ExpansionTile(
                        initiallyExpanded: _completedExpanded,
                        onExpansionChanged: (v) =>
                            setState(() => _completedExpanded = v),
                        leading: Icon(
                          Icons.check_circle_outline_rounded,
                          color: cs.primary,
                        ),
                        title: Text(
                          'Completed (${done.length})',
                          style:
                              Theme.of(context).textTheme.titleSmall,
                        ),
                        children: done.map((task) {
                          return Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 3),
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: TaskTile(
                                task: task,
                                groupName: groupName,
                                onToggle: () => _toggleTask(task),
                                onEdit: () => context
                                    .push('/tasks/edit/${task.id}'),
                                onDelete: () =>
                                    _deleteTask(context, task),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),

              const SliverToBoxAdapter(
                  child: SizedBox(height: 100)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            context.push('/tasks/new?groupId=${widget.groupId}'),
        tooltip: 'New task',
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  PopupMenuItem<_SortMode> _sortItem(
      _SortMode mode, IconData icon, String label) {
    final selected = _sortMode == mode;
    return PopupMenuItem(
      value: mode,
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : null),
          const SizedBox(width: 10),
          Text(label,
              style: selected
                  ? TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700)
                  : null),
          if (selected) ...[
            const Spacer(),
            Icon(Icons.check_rounded,
                size: 16,
                color: Theme.of(context).colorScheme.primary),
          ],
        ],
      ),
    );
  }

  String _sortLabel(_SortMode mode) {
    switch (mode) {
      case _SortMode.manual:
        return 'Manual';
      case _SortMode.dueDate:
        return 'By due date';
      case _SortMode.priority:
        return 'By priority';
      case _SortMode.creation:
        return 'By creation';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reorderable task list sliver (manual sort mode)
// ─────────────────────────────────────────────────────────────────────────────

class _ReorderableTaskList extends StatelessWidget {
  const _ReorderableTaskList({
    required this.tasks,
    required this.groupName,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onReorder,
  });

  final List<Task> tasks;
  final String groupName;
  final Future<void> Function(Task) onToggle;
  final void Function(Task) onEdit;
  final Future<void> Function(Task) onDelete;
  final Future<void> Function(int, int) onReorder;

  @override
  Widget build(BuildContext context) {
    return SliverReorderableList(
      itemCount: tasks.length,
      onReorder: (oldIndex, newIndex) => onReorder(oldIndex, newIndex),
      proxyDecorator: (child, index, animation) => Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(16),
        child: child,
      ),
      itemBuilder: (context, index) {
        final task = tasks[index];
        return ReorderableDragStartListener(
          key: ValueKey(task.id),
          index: index,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Card(
              margin: EdgeInsets.zero,
              child: TaskTile(
                task: task,
                groupName: groupName,
                onToggle: () => onToggle(task),
                onEdit: () => onEdit(task),
                onDelete: () => onDelete(task),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyTasksState extends StatelessWidget {
  const _EmptyTasksState({required this.groupName, required this.onAdd});

  final String groupName;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.task_alt_rounded,
              size: 72, color: cs.onSurface.withOpacity(0.2)),
          const SizedBox(height: 16),
          Text(
            'No tasks in $groupName',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: cs.onSurface.withOpacity(0.5),
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add your first task',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface.withOpacity(0.4),
                ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Task'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _GroupEditDialog — inline edit dialog (reused from tasks_screen pattern)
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

class _GroupEditDialog extends StatefulWidget {
  const _GroupEditDialog({required this.group, required this.onSave});

  final TaskGroup group;
  final Future<void> Function(String name, Color color, IconData icon) onSave;

  @override
  State<_GroupEditDialog> createState() => _GroupEditDialogState();
}

class _GroupEditDialogState extends State<_GroupEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late Color _selectedColor;
  late IconData _selectedIcon;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.group.name);
    _selectedColor = widget.group.color;
    _selectedIcon = widget.group.icon;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await widget.onSave(
        _nameCtrl.text.trim(), _selectedColor, _selectedIcon);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Edit Group'),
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
                TextFormField(
                  controller: _nameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Group name'),
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 20),
                Text('Color',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: cs.onSurfaceVariant,
                        )),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppTheme.presetColors.map((color) {
                    final selected = _selectedColor.value == color.value;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedColor = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: cs.onSurface, width: 3)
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
                Text('Icon',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: cs.onSurfaceVariant,
                        )),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _kGroupIcons.map((icon) {
                    final selected =
                        _selectedIcon.codePoint == icon.codePoint;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _selectedIcon = icon),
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
              : const Text('Save'),
        ),
      ],
    );
  }
}
