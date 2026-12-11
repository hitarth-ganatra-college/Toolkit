import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/database/database_helper.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/utils/app_date_utils.dart';
import '../../models/reminder.dart';
import '../../models/task.dart';
import '../../providers/group_provider.dart';
import '../../providers/task_provider.dart';
import '../reminders/reminder_form_widget.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TaskFormScreen
// ─────────────────────────────────────────────────────────────────────────────

class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({super.key, this.taskId, this.groupId});

  /// If set, we're in edit mode.
  final String? taskId;

  /// Pre-selected group (used when navigating from a group detail page).
  final String? groupId;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  // Form state
  String? _selectedGroupId;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  TaskPriority _priority = TaskPriority.medium;
  List<int> _reminderMinutes = [];

  // Existing data (edit mode)
  Task? _existingTask;
  List<Reminder> _existingReminders = [];

  bool _loading = true;
  bool _saving = false;

  bool get _isEdit => widget.taskId != null;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _selectedGroupId = widget.groupId;
    _loadExisting();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  // ── Load existing task (edit mode) ────────────────────────────────────────

  Future<void> _loadExisting() async {
    if (!_isEdit) {
      setState(() => _loading = false);
      return;
    }
    final dao = ref.read(taskDaoProvider);
    final task = await dao.getById(widget.taskId!);
    if (task != null) {
      _existingTask = task;
      _titleCtrl.text = task.title;
      _descriptionCtrl.text = task.description ?? '';
      _selectedGroupId = task.groupId;
      _dueDate = task.dueDate;
      _priority = task.priority;
      if (task.dueTime != null) {
        final parts = task.dueTime!.split(':');
        _dueTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }

      // Load existing reminders
      final db = await DatabaseHelper.instance.db;
      final rows = await db.query(
        'reminders',
        where: 'entity_id = ? AND entity_type = ?',
        whereArgs: [task.id, ReminderEntityType.task.index],
      );
      _existingReminders = rows.map(Reminder.fromMap).toList();
      _reminderMinutes =
          _existingReminders.map((r) => r.minutesBefore).toList();
    }
    if (mounted) setState(() => _loading = false);
  }

  // ── Date / Time pickers ───────────────────────────────────────────────────

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _dueTime = picked);
  }

  void _clearDate() => setState(() {
        _dueDate = null;
        _dueTime = null;
      });

  void _clearTime() => setState(() => _dueTime = null);

  // ── Save ──────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final dueTimeStr = _dueTime != null
          ? '${_dueTime!.hour.toString().padLeft(2, '0')}:'
              '${_dueTime!.minute.toString().padLeft(2, '0')}'
          : null;

      late Task task;

      if (_isEdit && _existingTask != null) {
        // Update existing
        task = _existingTask!.copyWith(
          title: _titleCtrl.text.trim(),
          description: _descriptionCtrl.text.trim().isEmpty
              ? null
              : _descriptionCtrl.text.trim(),
          groupId: _selectedGroupId,
          dueDate: _dueDate,
          dueTime: dueTimeStr,
          priority: _priority,
        );
        await ref.read(taskProvider.notifier).updateTask(task);
      } else {
        // Insert new
        final tasks = ref.read(taskProvider).valueOrNull ?? [];
        task = Task.create(
          groupId: _selectedGroupId,
          title: _titleCtrl.text.trim(),
          description: _descriptionCtrl.text.trim().isEmpty
              ? null
              : _descriptionCtrl.text.trim(),
          dueDate: _dueDate,
          dueTime: dueTimeStr,
          priority: _priority,
          sortOrder: tasks.length,
        );
        await ref.read(taskProvider.notifier).add(task);
      }

      // ── Reminders ─────────────────────────────────────────────────────────
      await _syncReminders(task, dueTimeStr);

      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving task: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _syncReminders(Task task, String? dueTimeStr) async {
    final db = await DatabaseHelper.instance.db;

    // Cancel and delete old reminders
    for (final r in _existingReminders) {
      await NotificationService.instance.cancelReminder(r.notifId);
    }
    await db.delete(
      'reminders',
      where: 'entity_id = ? AND entity_type = ?',
      whereArgs: [task.id, ReminderEntityType.task.index],
    );

    // Schedule new reminders if dueDate is set
    if (_dueDate == null) return;

    if (dueTimeStr == null) {
      // User specified: "if there is no time in task, we've to assume the task is gonna be for 12pm noon,
      // so we remind him at noon and then every 6 hours, till the day ends so 2 times" (12:00 and 18:00).
      final reminderTimes = [
        DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day, 12, 0),
        DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day, 18, 0),
      ];

      for (var i = 0; i < reminderTimes.length; i++) {
        final fireAt = reminderTimes[i];
        final notifId = NotificationService.notifIdFor(task.id, offset: i);
        final reminder = Reminder.create(
          entityType: ReminderEntityType.task,
          entityId: task.id,
          minutesBefore: 0,
          scheduledDateTime: fireAt,
          notifId: notifId,
        );

        await db.insert('reminders', reminder.toMap());
        await NotificationService.instance.scheduleTaskReminder(
          reminder: reminder,
          taskTitle: task.title,
          dueDateTime: fireAt,
        );
      }
      return;
    }

    final dueDateTime = task.fullDueDateTime ??
        DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day, 12, 0);

    for (var i = 0; i < _reminderMinutes.length; i++) {
      final minutes = _reminderMinutes[i];
      final notifId = NotificationService.notifIdFor(task.id, offset: i);
      final reminder = Reminder.create(
        entityType: ReminderEntityType.task,
        entityId: task.id,
        minutesBefore: minutes,
        scheduledDateTime: dueDateTime.subtract(Duration(minutes: minutes)),
        notifId: notifId,
      );

      await db.insert('reminders', reminder.toMap());
      await NotificationService.instance.scheduleTaskReminder(
        reminder: reminder,
        taskTitle: task.title,
        dueDateTime: dueDateTime,
      );
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final groupsAsync = ref.watch(groupProvider);
    final groups = groupsAsync.valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Task' : 'New Task'),
        actions: [
          TextButton(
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
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Title ──────────────────────────────────────────────────────
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'What needs to be done?',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 1,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 16),

            // ── Description ────────────────────────────────────────────────
            TextFormField(
              controller: _descriptionCtrl,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add details (optional)',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLines: 3,
              minLines: 1,
            ),
            const SizedBox(height: 16),

            // ── Group selector ─────────────────────────────────────────────
            DropdownButtonFormField<String?>(
              value: _selectedGroupId,
              decoration: const InputDecoration(
                labelText: 'Group',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
              borderRadius: BorderRadius.circular(12),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('No group'),
                ),
                ...groups.map((g) => DropdownMenuItem<String?>(
                      value: g.id,
                      child: Row(
                        children: [
                          Icon(g.icon, color: g.color, size: 18),
                          const SizedBox(width: 8),
                          Text(g.name),
                        ],
                      ),
                    )),
              ],
              onChanged: (v) => setState(() => _selectedGroupId = v),
            ),
            const SizedBox(height: 20),

            // ── Due Date ───────────────────────────────────────────────────
            _SectionLabel(
              icon: Icons.calendar_today_rounded,
              label: 'Due Date',
            ),
            const SizedBox(height: 8),
            _DateTimeRow(
              value: _dueDate != null
                  ? AppDateUtils.formatDate(_dueDate!)
                  : null,
              placeholder: 'Set due date',
              icon: Icons.calendar_today_outlined,
              onTap: _pickDate,
              onClear: _dueDate != null ? _clearDate : null,
            ),
            const SizedBox(height: 8),

            // ── Due Time ───────────────────────────────────────────────────
            _DateTimeRow(
              value: _dueTime != null
                  ? _dueTime!.format(context)
                  : null,
              placeholder: 'Set due time',
              icon: Icons.access_time_rounded,
              onTap: _dueDate != null ? _pickTime : null,
              onClear: _dueTime != null ? _clearTime : null,
              disabled: _dueDate == null,
            ),
            if (_dueDate == null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text(
                  'Set a due date first to add a time',
                  style: textTheme.bodySmall
                      ?.copyWith(color: cs.onSurface.withOpacity(0.4)),
                ),
              ),
            const SizedBox(height: 20),

            // ── Priority ───────────────────────────────────────────────────
            _SectionLabel(
              icon: Icons.flag_rounded,
              label: 'Priority',
            ),
            const SizedBox(height: 10),
            Row(
              children: TaskPriority.values.map((p) {
                final color = AppTheme.priorityColor(p.index, cs);
                final selected = _priority == p;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Center(
                        child: Text(
                          _priorityLabel(p),
                          style: TextStyle(
                            color: selected ? color : cs.onSurfaceVariant,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      selected: selected,
                      onSelected: (_) => setState(() => _priority = p),
                      selectedColor: color.withOpacity(0.15),
                      side: BorderSide(
                        color: selected ? color : cs.outlineVariant,
                        width: selected ? 2 : 1,
                      ),
                      checkmarkColor: color,
                      showCheckmark: false,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ── Reminders ──────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ReminderFormWidget(
                selectedMinutes: _reminderMinutes,
                onChanged: (v) => setState(() => _reminderMinutes = v),
              ),
            ),
            if (_reminderMinutes.isNotEmpty && _dueDate == null)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 14, color: cs.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Reminders require a due date to be scheduled',
                        style: textTheme.bodySmall
                            ?.copyWith(color: cs.error),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 40),

            // ── Save button (bottom) ───────────────────────────────────────
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      _isEdit ? 'Save Changes' : 'Create Task',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String _priorityLabel(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: cs.primary),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: cs.onSurface,
              ),
        ),
      ],
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({
    required this.placeholder,
    required this.icon,
    required this.onTap,
    this.value,
    this.onClear,
    this.disabled = false,
  });

  final String placeholder;
  final IconData icon;
  final VoidCallback? onTap;
  final String? value;
  final VoidCallback? onClear;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasValue = value != null;

    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: disabled
              ? cs.surfaceContainerHighest.withOpacity(0.3)
              : cs.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: disabled
                  ? cs.onSurface.withOpacity(0.2)
                  : hasValue
                      ? cs.primary
                      : cs.onSurface.withOpacity(0.5),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value ?? placeholder,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: disabled
                          ? cs.onSurface.withOpacity(0.2)
                          : hasValue
                              ? cs.onSurface
                              : cs.onSurface.withOpacity(0.5),
                      fontWeight:
                          hasValue ? FontWeight.w600 : FontWeight.w400,
                    ),
              ),
            ),
            if (hasValue && onClear != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: cs.onSurface.withOpacity(0.4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
