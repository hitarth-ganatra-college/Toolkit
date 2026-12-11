import 'package:uuid/uuid.dart';

enum ReminderEntityType { task, habit }

class Reminder {
  final String id;
  final ReminderEntityType entityType;
  final String entityId;
  final int minutesBefore;
  /// For tasks: exact scheduled datetime. For habits: null (recurring).
  final DateTime? scheduledDateTime;
  /// The integer ID used by flutter_local_notifications.
  final int notifId;
  final DateTime createdAt;

  const Reminder({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.minutesBefore,
    this.scheduledDateTime,
    required this.notifId,
    required this.createdAt,
  });

  factory Reminder.create({
    required ReminderEntityType entityType,
    required String entityId,
    required int minutesBefore,
    DateTime? scheduledDateTime,
    required int notifId,
  }) {
    return Reminder(
      id: const Uuid().v4(),
      entityType: entityType,
      entityId: entityId,
      minutesBefore: minutesBefore,
      scheduledDateTime: scheduledDateTime,
      notifId: notifId,
      createdAt: DateTime.now(),
    );
  }

  Reminder copyWith({
    String? id,
    ReminderEntityType? entityType,
    String? entityId,
    int? minutesBefore,
    Object? scheduledDateTime = _omit,
    int? notifId,
    DateTime? createdAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      minutesBefore: minutesBefore ?? this.minutesBefore,
      scheduledDateTime: scheduledDateTime == _omit
          ? this.scheduledDateTime
          : scheduledDateTime as DateTime?,
      notifId: notifId ?? this.notifId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'entity_type': entityType.index,
        'entity_id': entityId,
        'minutes_before': minutesBefore,
        'scheduled_date_time': scheduledDateTime?.toIso8601String(),
        'notif_id': notifId,
        'created_at': createdAt.toIso8601String(),
      };

  factory Reminder.fromMap(Map<String, dynamic> m) => Reminder(
        id: m['id'] as String,
        entityType: ReminderEntityType.values[m['entity_type'] as int],
        entityId: m['entity_id'] as String,
        minutesBefore: m['minutes_before'] as int,
        scheduledDateTime: m['scheduled_date_time'] != null
            ? DateTime.parse(m['scheduled_date_time'] as String)
            : null,
        notifId: m['notif_id'] as int,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  /// Human-readable label
  String get label {
    if (minutesBefore == 0) return 'At time of event';
    if (minutesBefore < 60) return '$minutesBefore min before';
    final h = minutesBefore ~/ 60;
    final m = minutesBefore % 60;
    if (m == 0) return '$h hr before';
    return '${h}h ${m}m before';
  }

  static const List<int> presets = [0, 5, 10, 15, 30, 60, 120, 1440];
}

const _omit = Object();
