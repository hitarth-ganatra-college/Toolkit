import 'package:uuid/uuid.dart';

enum TaskPriority { low, medium, high }

class Task {
  final String id;
  final String? groupId;
  final String title;
  final String? description;
  final DateTime? dueDate;
  final String? dueTime; // "HH:MM" 24-hour
  final TaskPriority priority;
  final bool isCompleted;
  final DateTime? completedAt;
  final int sortOrder;
  final String? parentTaskId; // reserved for sub-tasks
  final DateTime createdAt;

  const Task({
    required this.id,
    this.groupId,
    required this.title,
    this.description,
    this.dueDate,
    this.dueTime,
    this.priority = TaskPriority.medium,
    this.isCompleted = false,
    this.completedAt,
    this.sortOrder = 0,
    this.parentTaskId,
    required this.createdAt,
  });

  factory Task.create({
    String? groupId,
    required String title,
    String? description,
    DateTime? dueDate,
    String? dueTime,
    TaskPriority priority = TaskPriority.medium,
    int sortOrder = 0,
  }) {
    return Task(
      id: const Uuid().v4(),
      groupId: groupId,
      title: title,
      description: description,
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      sortOrder: sortOrder,
      createdAt: DateTime.now(),
    );
  }

  Task copyWith({
    String? id,
    Object? groupId = _omit,
    String? title,
    Object? description = _omit,
    Object? dueDate = _omit,
    Object? dueTime = _omit,
    TaskPriority? priority,
    bool? isCompleted,
    Object? completedAt = _omit,
    int? sortOrder,
    Object? parentTaskId = _omit,
    DateTime? createdAt,
  }) {
    return Task(
      id: id ?? this.id,
      groupId: groupId == _omit ? this.groupId : groupId as String?,
      title: title ?? this.title,
      description:
          description == _omit ? this.description : description as String?,
      dueDate: dueDate == _omit ? this.dueDate : dueDate as DateTime?,
      dueTime: dueTime == _omit ? this.dueTime : dueTime as String?,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt:
          completedAt == _omit ? this.completedAt : completedAt as DateTime?,
      sortOrder: sortOrder ?? this.sortOrder,
      parentTaskId: parentTaskId == _omit
          ? this.parentTaskId
          : parentTaskId as String?,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'group_id': groupId,
        'title': title,
        'description': description,
        'due_date': dueDate?.toIso8601String(),
        'due_time': dueTime,
        'priority': priority.index,
        'is_completed': isCompleted ? 1 : 0,
        'completed_at': completedAt?.toIso8601String(),
        'sort_order': sortOrder,
        'parent_task_id': parentTaskId,
        'created_at': createdAt.toIso8601String(),
      };

  factory Task.fromMap(Map<String, dynamic> m) => Task(
        id: m['id'] as String,
        groupId: m['group_id'] as String?,
        title: m['title'] as String,
        description: m['description'] as String?,
        dueDate: m['due_date'] != null
            ? DateTime.parse(m['due_date'] as String)
            : null,
        dueTime: m['due_time'] as String?,
        priority: TaskPriority.values[m['priority'] as int],
        isCompleted: (m['is_completed'] as int) == 1,
        completedAt: m['completed_at'] != null
            ? DateTime.parse(m['completed_at'] as String)
            : null,
        sortOrder: m['sort_order'] as int,
        parentTaskId: m['parent_task_id'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  /// Returns the full due DateTime if both dueDate and dueTime are set.
  /// If [dueTime] is null, it represents the end of the due day (23:59:59.999)
  /// so that tasks without a specific time are only overdue after the day ends.
  DateTime? get fullDueDateTime {
    if (dueDate == null) return null;
    if (dueTime == null) {
      return DateTime(
        dueDate!.year,
        dueDate!.month,
        dueDate!.day,
        23,
        59,
        59,
        999,
      );
    }
    final parts = dueTime!.split(':');
    return DateTime(
      dueDate!.year,
      dueDate!.month,
      dueDate!.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
    );
  }

  /// Returns whether this task is past its due date/time and not completed.
  /// If dueTime is null, the task is due for the day and is only overdue after the day ends.
  bool get isOverdue {
    if (isCompleted) return false;
    if (dueDate == null) return false;
    final now = DateTime.now();
    if (dueTime == null) {
      final today = DateTime(now.year, now.month, now.day);
      final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
      return due.isBefore(today);
    }
    final due = fullDueDateTime;
    if (due == null) return false;
    return due.isBefore(now);
  }
}

const _omit = Object();
