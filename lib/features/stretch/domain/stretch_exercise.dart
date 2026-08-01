class StretchExercise {
  const StretchExercise({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.posture,
    required this.minDurationSeconds,
    required this.maxDurationSeconds,
    required this.instructions,
    required this.safetyNote,
    required this.assetPath,
  });

  final String id;
  final String name;
  final String bodyPart;
  final String posture;
  final int minDurationSeconds;
  final int maxDurationSeconds;
  final String instructions;
  final String safetyNote;
  final String assetPath;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'body_part': bodyPart,
    'posture': posture,
    'min_duration_seconds': minDurationSeconds,
    'max_duration_seconds': maxDurationSeconds,
    'instructions': instructions,
    'safety_note': safetyNote,
    'asset_path': assetPath,
  };

  factory StretchExercise.fromMap(Map<String, Object?> map) {
    return StretchExercise(
      id: map['id']! as String,
      name: map['name']! as String,
      bodyPart: map['body_part']! as String,
      posture: map['posture']! as String,
      minDurationSeconds: map['min_duration_seconds']! as int,
      maxDurationSeconds: map['max_duration_seconds']! as int,
      instructions: map['instructions']! as String,
      safetyNote: map['safety_note']! as String,
      assetPath: map['asset_path']! as String,
    );
  }
}
