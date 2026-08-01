import 'dart:convert';

import 'stretch_routine.dart';

class StretchSession {
  const StretchSession({
    required this.id,
    required this.routineId,
    required this.routineTitle,
    required this.source,
    required this.startedAt,
    required this.completedAt,
    required this.totalDurationSeconds,
    required this.completedExerciseCount,
    required this.bodyParts,
  });

  final String id;
  final String routineId;
  final String routineTitle;
  final RoutineSource source;
  final DateTime startedAt;
  final DateTime completedAt;
  final int totalDurationSeconds;
  final int completedExerciseCount;
  final Set<String> bodyParts;

  Map<String, Object?> toMap() => {
    'id': id,
    'routine_id': routineId,
    'routine_title': routineTitle,
    'source': source.name,
    'started_at_utc': startedAt.toUtc().millisecondsSinceEpoch,
    'completed_at_utc': completedAt.toUtc().millisecondsSinceEpoch,
    'total_duration_seconds': totalDurationSeconds,
    'completed_exercise_count': completedExerciseCount,
    'body_parts_json': jsonEncode(bodyParts.toList()..sort()),
  };

  factory StretchSession.fromMap(Map<String, Object?> map) {
    return StretchSession(
      id: map['id']! as String,
      routineId: map['routine_id']! as String,
      routineTitle: map['routine_title']! as String,
      source: RoutineSource.values.byName(map['source']! as String),
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        map['started_at_utc']! as int,
        isUtc: true,
      ),
      completedAt: DateTime.fromMillisecondsSinceEpoch(
        map['completed_at_utc']! as int,
        isUtc: true,
      ),
      totalDurationSeconds: map['total_duration_seconds']! as int,
      completedExerciseCount: map['completed_exercise_count']! as int,
      bodyParts:
          (jsonDecode(map['body_parts_json']! as String) as List<Object?>)
              .cast<String>()
              .toSet(),
    );
  }
}
