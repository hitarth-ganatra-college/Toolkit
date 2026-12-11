import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class TaskGroup {
  final String id;
  final String name;
  final int colorValue; // Color.value
  final int iconCodePoint;
  final int sortOrder;
  final DateTime createdAt;

  const TaskGroup({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    this.sortOrder = 0,
    required this.createdAt,
  });

  Color get color => Color(colorValue);
  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');

  factory TaskGroup.create({
    required String name,
    required Color color,
    required IconData icon,
    int sortOrder = 0,
  }) {
    return TaskGroup(
      id: const Uuid().v4(),
      name: name,
      colorValue: color.value,
      iconCodePoint: icon.codePoint,
      sortOrder: sortOrder,
      createdAt: DateTime.now(),
    );
  }

  TaskGroup copyWith({
    String? id,
    String? name,
    int? colorValue,
    int? iconCodePoint,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return TaskGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color_value': colorValue,
        'icon_code_point': iconCodePoint,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
      };

  factory TaskGroup.fromMap(Map<String, dynamic> m) => TaskGroup(
        id: m['id'] as String,
        name: m['name'] as String,
        colorValue: m['color_value'] as int,
        iconCodePoint: m['icon_code_point'] as int,
        sortOrder: m['sort_order'] as int,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  /// Default groups shown on first launch
  static List<TaskGroup> get defaults => [
        TaskGroup.create(
          name: 'Personal',
          color: const Color(0xFF5C6BC0),
          icon: Icons.person_outline_rounded,
        ),
        TaskGroup.create(
          name: 'Work',
          color: const Color(0xFF039BE5),
          icon: Icons.work_outline_rounded,
        ),
        TaskGroup.create(
          name: 'Home',
          color: const Color(0xFF43A047),
          icon: Icons.home_outlined,
        ),
      ];
}
