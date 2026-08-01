import 'dart:convert';

class StretchExercise {
  const StretchExercise({
    required this.id,
    required this.name,
    required this.bodyPart,
    required this.posture,
    required this.difficulty,
    required this.defaultDurationSeconds,
    required this.minDurationSeconds,
    required this.maxDurationSeconds,
    required this.instructions,
    required this.safetyNote,
    required this.accessibilityLabel,
    required this.contraindications,
    required this.assetPath,
    required this.licenseId,
    required this.source,
  });

  final String id;
  final String name;
  final String bodyPart;
  final String posture;
  final String difficulty;
  final int defaultDurationSeconds;
  final int minDurationSeconds;
  final int maxDurationSeconds;
  final String instructions;
  final String safetyNote;
  final String accessibilityLabel;
  final List<String> contraindications;
  final String assetPath;
  final String licenseId;
  final String source;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'body_part': bodyPart,
    'posture': posture,
    'difficulty': difficulty,
    'default_duration_seconds': defaultDurationSeconds,
    'min_duration_seconds': minDurationSeconds,
    'max_duration_seconds': maxDurationSeconds,
    'instructions': instructions,
    'safety_note': safetyNote,
    'accessibility_label': accessibilityLabel,
    'contraindications_json': jsonEncode(contraindications),
    'asset_path': assetPath,
    'license_id': licenseId,
    'source': source,
  };

  factory StretchExercise.fromMap(Map<String, Object?> map) {
    return StretchExercise(
      id: map['id']! as String,
      name: map['name']! as String,
      bodyPart: map['body_part']! as String,
      posture: map['posture']! as String,
      difficulty: map['difficulty']! as String,
      defaultDurationSeconds: map['default_duration_seconds']! as int,
      minDurationSeconds: map['min_duration_seconds']! as int,
      maxDurationSeconds: map['max_duration_seconds']! as int,
      instructions: map['instructions']! as String,
      safetyNote: map['safety_note']! as String,
      accessibilityLabel: map['accessibility_label']! as String,
      contraindications: List<String>.unmodifiable(
        (jsonDecode(map['contraindications_json']! as String) as List)
            .cast<String>(),
      ),
      assetPath: map['asset_path']! as String,
      licenseId: map['license_id']! as String,
      source: map['source']! as String,
    );
  }
}
