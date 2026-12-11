import 'package:uuid/uuid.dart';

enum HabitLogStatus { completed, failed, skipped }

class HabitLog {
  final String id;
  final String habitId;
  final DateTime date; // date only, time is midnight
  final HabitLogStatus status;
  final DateTime createdAt;

  const HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    required this.status,
    required this.createdAt,
  });

  factory HabitLog.create({
    required String habitId,
    required DateTime date,
    required HabitLogStatus status,
  }) {
    return HabitLog(
      id: const Uuid().v4(),
      habitId: habitId,
      date: DateTime(date.year, date.month, date.day),
      status: status,
      createdAt: DateTime.now(),
    );
  }

  HabitLog copyWith({
    String? id,
    String? habitId,
    DateTime? date,
    HabitLogStatus? status,
    DateTime? createdAt,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'habit_id': habitId,
        'date': '${date.year.toString().padLeft(4, '0')}-'
            '${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
        'status': status.index,
        'created_at': createdAt.toIso8601String(),
      };

  factory HabitLog.fromMap(Map<String, dynamic> m) => HabitLog(
        id: m['id'] as String,
        habitId: m['habit_id'] as String,
        date: DateTime.parse(m['date'] as String),
        status: HabitLogStatus.values[m['status'] as int],
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  bool get isCompleted => status == HabitLogStatus.completed;
  bool get isFailed => status == HabitLogStatus.failed;
}
