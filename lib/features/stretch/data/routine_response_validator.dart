import '../domain/routine_generation.dart';
import '../domain/stretch_exercise.dart';
import '../domain/stretch_routine.dart';
import 'stretch_catalog.dart';

class RoutineResponseValidator {
  RoutineResponseValidator(StretchCatalog catalog, {DateTime Function()? clock})
    : _catalog = catalog,
      _clock = clock ?? DateTime.now,
      _exerciseById = {
        for (final exercise in catalog.exercises) exercise.id: exercise,
      };

  final StretchCatalog _catalog;
  final DateTime Function() _clock;
  final Map<String, StretchExercise> _exerciseById;

  RoutineGenerationOutcome parse(
    Object? value, {
    required int targetDurationSeconds,
  }) {
    final json = _asMap(value);
    final status = _requiredString(json, 'status');
    return switch (status) {
      'routine' => _parseRoutine(json, targetDurationSeconds),
      'blocked' => _parseBlocked(json),
      _ => throw const FormatException('알 수 없는 루틴 응답 상태입니다.'),
    };
  }

  RoutineReady _parseRoutine(
    Map<String, Object?> json,
    int targetDurationSeconds,
  ) {
    final source = _requiredString(json, 'source');
    if (source != 'ai' && source != 'preset_fallback') {
      throw const FormatException('알 수 없는 루틴 출처입니다.');
    }
    final schemaVersion = _requiredInt(json, 'catalogSchemaVersion');
    if (schemaVersion != _catalog.schemaVersion) {
      throw const FormatException('카탈로그 버전이 일치하지 않습니다.');
    }
    final rawSteps = json['exercises'];
    if (rawSteps is! List || rawSteps.isEmpty || rawSteps.length > 30) {
      throw const FormatException('루틴에는 1~30개의 동작이 필요합니다.');
    }

    var total = 0;
    final steps = <RoutineStep>[];
    for (var position = 0; position < rawSteps.length; position += 1) {
      final step = _asMap(rawSteps[position]);
      final exerciseId = _requiredString(step, 'exerciseId');
      final duration = _requiredInt(step, 'durationSeconds');
      final exercise = _exerciseById[exerciseId];
      if (exercise == null ||
          duration < exercise.minDurationSeconds ||
          duration > exercise.maxDurationSeconds) {
        throw FormatException('허용되지 않은 동작 또는 시간입니다: $exerciseId');
      }
      total += duration;
      steps.add(
        RoutineStep(
          exerciseId: exerciseId,
          durationSeconds: duration,
          position: position,
        ),
      );
    }

    if (_requiredInt(json, 'totalDurationSeconds') != total ||
        !_isWithinTarget(total, targetDurationSeconds)) {
      throw const FormatException('루틴 총시간이 요청 범위를 벗어났습니다.');
    }
    final title = _safeText(json, 'title');
    final rationale = _safeText(json, 'rationale');
    final safetyNotice = _safeText(json, 'safetyNotice');
    return RoutineReady(
      routine: StretchRoutine(
        id: _requiredString(json, 'routineId'),
        title: title,
        source: source == 'ai' ? RoutineSource.ai : RoutineSource.preset,
        createdAt: _clock().toUtc(),
        steps: List.unmodifiable(steps),
        rationale: rationale,
      ),
      totalDurationSeconds: total,
      safetyNotice: safetyNotice,
      catalogSchemaVersion: schemaVersion,
      usedFallback: source == 'preset_fallback',
    );
  }

  RoutineBlocked _parseBlocked(Map<String, Object?> json) {
    if (_requiredString(json, 'code') != 'SAFETY_BLOCKED') {
      throw const FormatException('알 수 없는 안전 차단 코드입니다.');
    }
    final schemaVersion = _requiredInt(json, 'catalogSchemaVersion');
    if (schemaVersion != _catalog.schemaVersion) {
      throw const FormatException('카탈로그 버전이 일치하지 않습니다.');
    }
    return RoutineBlocked(
      message: _safeText(json, 'message'),
      catalogSchemaVersion: schemaVersion,
    );
  }

  static bool _isWithinTarget(int total, int target) {
    final proportional = (target * 0.15).round();
    final tolerance = proportional < 20 ? 20 : proportional;
    return (total - target).abs() <= tolerance;
  }

  static Map<String, Object?> _asMap(Object? value) {
    if (value is! Map) {
      throw const FormatException('JSON 객체가 필요합니다.');
    }
    return value.cast<String, Object?>();
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$key 문자열이 필요합니다.');
    }
    return value;
  }

  static int _requiredInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! int) {
      throw FormatException('$key 정수가 필요합니다.');
    }
    return value;
  }

  static String _safeText(Map<String, Object?> json, String key) {
    final value = _requiredString(json, key);
    if (RegExp(
      r'<[^>]+>|https?://|\[[^\]]+\]\([^)]*\)|```',
      caseSensitive: false,
    ).hasMatch(value)) {
      throw FormatException('$key에 허용되지 않은 마크업이 있습니다.');
    }
    return value;
  }
}
