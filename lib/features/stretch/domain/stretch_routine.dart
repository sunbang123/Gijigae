enum RoutineSource { ai, preset }

class RoutineStep {
  const RoutineStep({
    required this.exerciseId,
    required this.durationSeconds,
    required this.position,
  });

  final String exerciseId;
  final int durationSeconds;
  final int position;
}

class StretchRoutine {
  const StretchRoutine({
    required this.id,
    required this.title,
    required this.source,
    required this.createdAt,
    required this.steps,
    this.rationale,
  });

  final String id;
  final String title;
  final RoutineSource source;
  final DateTime createdAt;
  final List<RoutineStep> steps;
  final String? rationale;
}
