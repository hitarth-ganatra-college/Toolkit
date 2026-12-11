import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

enum HabitFrequency { daily, weekly, monthly }
enum HabitGoalType { none, streak, totalDays }

class Habit {
  final String id;
  final String name;
  final String? description;
  final int colorValue;
  final int iconCodePoint;

  // Frequency
  final HabitFrequency frequencyType;
  final int? targetDaysPerWeek;  // 1–7 (weekly)
  final int? targetDaysPerMonth; // 1–31 (monthly)
  /// Days of week: 0=Mon, 1=Tue, …, 6=Sun
  /// For daily this is empty. For weekly/monthly this is the set of days.
  final List<int> scheduledDays;
  final bool autoAssignDays;

  // Goal
  final HabitGoalType goalType;
  final int? goalTarget;
  final DateTime? endDate;

  // Reminder — stored as "HH:MM"
  final String? reminderTime;

  final DateTime startDate;
  final DateTime createdAt;

  const Habit({
    required this.id,
    required this.name,
    this.description,
    required this.colorValue,
    required this.iconCodePoint,
    required this.frequencyType,
    this.targetDaysPerWeek,
    this.targetDaysPerMonth,
    required this.scheduledDays,
    this.autoAssignDays = true,
    this.goalType = HabitGoalType.none,
    this.goalTarget,
    this.endDate,
    this.reminderTime,
    required this.startDate,
    required this.createdAt,
  });

  Color get color => Color(colorValue);
  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  factory Habit.create({
    required String name,
    String? description,
    required Color color,
    required IconData icon,
    HabitFrequency frequencyType = HabitFrequency.daily,
    int? targetDaysPerWeek,
    int? targetDaysPerMonth,
    List<int> scheduledDays = const [],
    bool autoAssignDays = true,
    HabitGoalType goalType = HabitGoalType.none,
    int? goalTarget,
    DateTime? endDate,
    String? reminderTime,
    DateTime? startDate,
  }) {
    return Habit(
      id: const Uuid().v4(),
      name: name,
      description: description,
      colorValue: color.value,
      iconCodePoint: icon.codePoint,
      frequencyType: frequencyType,
      targetDaysPerWeek: targetDaysPerWeek,
      targetDaysPerMonth: targetDaysPerMonth,
      scheduledDays: scheduledDays,
      autoAssignDays: autoAssignDays,
      goalType: goalType,
      goalTarget: goalTarget,
      endDate: endDate,
      reminderTime: reminderTime,
      startDate: startDate ?? DateTime.now(),
      createdAt: DateTime.now(),
    );
  }

  Habit copyWith({
    String? id,
    String? name,
    Object? description = _omit,
    int? colorValue,
    int? iconCodePoint,
    HabitFrequency? frequencyType,
    Object? targetDaysPerWeek = _omit,
    Object? targetDaysPerMonth = _omit,
    List<int>? scheduledDays,
    bool? autoAssignDays,
    HabitGoalType? goalType,
    Object? goalTarget = _omit,
    Object? endDate = _omit,
    Object? reminderTime = _omit,
    DateTime? startDate,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      name: name ?? this.name,
      description:
          description == _omit ? this.description : description as String?,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      frequencyType: frequencyType ?? this.frequencyType,
      targetDaysPerWeek: targetDaysPerWeek == _omit
          ? this.targetDaysPerWeek
          : targetDaysPerWeek as int?,
      targetDaysPerMonth: targetDaysPerMonth == _omit
          ? this.targetDaysPerMonth
          : targetDaysPerMonth as int?,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      autoAssignDays: autoAssignDays ?? this.autoAssignDays,
      goalType: goalType ?? this.goalType,
      goalTarget:
          goalTarget == _omit ? this.goalTarget : goalTarget as int?,
      endDate: endDate == _omit ? this.endDate : endDate as DateTime?,
      reminderTime: reminderTime == _omit
          ? this.reminderTime
          : reminderTime as String?,
      startDate: startDate ?? this.startDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'color_value': colorValue,
        'icon_code_point': iconCodePoint,
        'frequency_type': frequencyType.index,
        'target_days_per_week': targetDaysPerWeek,
        'target_days_per_month': targetDaysPerMonth,
        'scheduled_days': jsonEncode(scheduledDays),
        'auto_assign_days': autoAssignDays ? 1 : 0,
        'goal_type': goalType.index,
        'goal_target': goalTarget,
        'end_date': endDate?.toIso8601String(),
        'reminder_time': reminderTime,
        'start_date': startDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  factory Habit.fromMap(Map<String, dynamic> m) => Habit(
        id: m['id'] as String,
        name: m['name'] as String,
        description: m['description'] as String?,
        colorValue: m['color_value'] as int,
        iconCodePoint: m['icon_code_point'] as int,
        frequencyType: HabitFrequency.values[m['frequency_type'] as int],
        targetDaysPerWeek: m['target_days_per_week'] as int?,
        targetDaysPerMonth: m['target_days_per_month'] as int?,
        scheduledDays: (jsonDecode(m['scheduled_days'] as String) as List)
            .cast<int>(),
        autoAssignDays: (m['auto_assign_days'] as int) == 1,
        goalType: HabitGoalType.values[m['goal_type'] as int],
        goalTarget: m['goal_target'] as int?,
        endDate: m['end_date'] != null
            ? DateTime.parse(m['end_date'] as String)
            : null,
        reminderTime: m['reminder_time'] as String?,
        startDate: DateTime.parse(m['start_date'] as String),
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

const _omit = Object();
