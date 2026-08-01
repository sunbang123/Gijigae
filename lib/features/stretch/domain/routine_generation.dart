import 'stretch_routine.dart';

class RoutineGenerationRequest {
  const RoutineGenerationRequest({
    this.text,
    this.bodyParts = const {},
    this.posture,
    this.targetDurationSeconds = 180,
    this.inferPostureFromText = true,
  });

  final String? text;
  final Set<String> bodyParts;
  final String? posture;
  final int targetDurationSeconds;

  /// Local-generator hint only. It is deliberately excluded from [toJson]
  /// because it is not part of the server request contract.
  final bool inferPostureFromText;

  Map<String, Object?> toJson() => {
    'text': ?text,
    'bodyParts': bodyParts.toList()..sort(),
    'posture': ?posture,
    'targetDurationSeconds': targetDurationSeconds,
  };
}

sealed class RoutineGenerationOutcome {
  const RoutineGenerationOutcome();
}

class RoutineReady extends RoutineGenerationOutcome {
  const RoutineReady({
    required this.routine,
    required this.totalDurationSeconds,
    required this.safetyNotice,
    required this.catalogSchemaVersion,
    required this.usedFallback,
  });

  final StretchRoutine routine;
  final int totalDurationSeconds;
  final String safetyNotice;
  final int catalogSchemaVersion;
  final bool usedFallback;
}

class RoutineBlocked extends RoutineGenerationOutcome {
  const RoutineBlocked({
    required this.message,
    required this.catalogSchemaVersion,
  });

  final String message;
  final int catalogSchemaVersion;
}

enum RoutineGenerationErrorCode {
  invalidRequest,
  unauthorized,
  rateLimited,
  upstreamTimeout,
  upstreamQuota,
  upstreamRejected,
  upstreamUnavailable,
  invalidModelResponse,
  internalError,
  networkUnavailable,
}

class RoutineGenerationException implements Exception {
  const RoutineGenerationException({
    required this.code,
    required this.userMessage,
    required this.retryable,
    required this.fallbackAvailable,
    this.requestId,
  });

  final RoutineGenerationErrorCode code;
  final String userMessage;
  final bool retryable;
  final bool fallbackAvailable;
  final String? requestId;
}
