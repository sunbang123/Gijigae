import 'routine_generation.dart';
import 'stretch_exercise.dart';
import 'stretch_routine.dart';

/// Builds a routine entirely from the catalog bundled with the app.
///
/// This is the end-user path. It does not call Gemini or any other network
/// service, and it can only emit exercise IDs supplied by the approved catalog.
class LocalRoutineGenerator {
  LocalRoutineGenerator({
    required Iterable<StretchExercise> exercises,
    required this.catalogSchemaVersion,
    DateTime Function()? clock,
  }) : _exercises = List.unmodifiable(exercises),
       _clock = clock ?? DateTime.now {
    if (_exercises.isEmpty) {
      throw ArgumentError.value(exercises, 'exercises', '비어 있을 수 없습니다.');
    }
  }

  static const bodyParts = <String>[
    '목',
    '어깨',
    '등',
    '허리',
    '엉덩이',
    '손목',
    '종아리',
    '발목',
    '전신',
  ];

  static const safetyNotice = '편안한 범위에서 천천히 움직이세요. 통증, 저림, 어지럼이 느껴지면 즉시 중단하세요.';
  static const blockedMessage =
      '지금은 스트레칭을 추천하기 어렵습니다. 움직임을 멈추고, 증상이 심하거나 갑작스럽다면 의료 전문가 또는 지역 응급 서비스의 도움을 받으세요.';

  final List<StretchExercise> _exercises;
  final int catalogSchemaVersion;
  final DateTime Function() _clock;

  RoutineGenerationOutcome generate(RoutineGenerationRequest request) {
    if (request.targetDurationSeconds < 60 ||
        request.targetDurationSeconds > 600) {
      throw ArgumentError.value(
        request.targetDurationSeconds,
        'targetDurationSeconds',
        '60초에서 600초 사이여야 합니다.',
      );
    }

    final text = request.text?.trim() ?? '';
    if (_hasSafetyRisk(text)) {
      return RoutineBlocked(
        message: blockedMessage,
        catalogSchemaVersion: catalogSchemaVersion,
      );
    }

    final unknownBodyParts = request.bodyParts.difference(bodyParts.toSet());
    if (unknownBodyParts.isNotEmpty) {
      throw ArgumentError.value(
        unknownBodyParts,
        'bodyParts',
        '지원하지 않는 부위입니다.',
      );
    }
    if (request.posture != null &&
        request.posture != 'seated' &&
        request.posture != 'standing') {
      throw ArgumentError.value(
        request.posture,
        'posture',
        '앉기 또는 서기 자세만 지원합니다.',
      );
    }

    final requestedBodyParts = <String>{
      ...request.bodyParts,
      ..._inferBodyParts(text),
    };
    final requestedPosture =
        request.posture ??
        (request.inferPostureFromText ? _inferPosture(text) : null);

    var candidates = requestedPosture == null
        ? _exercises
        : _exercises
              .where((exercise) => exercise.posture == requestedPosture)
              .toList(growable: false);
    var postureRelaxed = false;
    if (candidates.isEmpty) {
      candidates = _exercises;
      postureRelaxed = true;
    }

    if (requestedBodyParts.isNotEmpty) {
      final exact = candidates
          .where((exercise) => requestedBodyParts.contains(exercise.bodyPart))
          .toList(growable: false);
      if (exact.isNotEmpty) {
        candidates = exact;
      }
    }

    final pool = _balanceByBodyPart(candidates, requestedBodyParts);
    final steps = _buildSteps(pool, request.targetDurationSeconds);
    final now = _clock().toUtc();
    final requestedPostureLabel = switch (requestedPosture) {
      'seated' => '앉아서',
      'standing' => '서서',
      _ => null,
    };
    final generatedBodyParts = <String>{
      for (final step in steps)
        _exercises
            .firstWhere((exercise) => exercise.id == step.exerciseId)
            .bodyPart,
    };
    final includedRequestedParts = bodyParts
        .where(
          (bodyPart) =>
              requestedBodyParts.contains(bodyPart) &&
              generatedBodyParts.contains(bodyPart),
        )
        .toList(growable: false);
    final omittedRequestedParts = bodyParts
        .where(
          (bodyPart) =>
              requestedBodyParts.contains(bodyPart) &&
              !generatedBodyParts.contains(bodyPart),
        )
        .toList(growable: false);
    final effectivePostureLabel = postureRelaxed ? null : requestedPostureLabel;

    return RoutineReady(
      routine: StretchRoutine(
        id: 'local_${now.microsecondsSinceEpoch}',
        title: _buildTitle(includedRequestedParts, effectivePostureLabel),
        source: RoutineSource.preset,
        createdAt: now,
        steps: List.unmodifiable(steps),
        rationale: _buildRationale(
          bodyParts: includedRequestedParts,
          omittedBodyParts: omittedRequestedParts,
          postureLabel: effectivePostureLabel,
          requestedPostureLabel: requestedPostureLabel,
          postureRelaxed: postureRelaxed,
        ),
      ),
      totalDurationSeconds: steps.fold(
        0,
        (total, step) => total + step.durationSeconds,
      ),
      safetyNotice: safetyNotice,
      catalogSchemaVersion: catalogSchemaVersion,
      usedFallback: false,
    );
  }

  List<RoutineStep> _buildSteps(
    List<StretchExercise> pool,
    int targetDurationSeconds,
  ) {
    final steps = <RoutineStep>[];
    var total = 0;
    var cursor = 0;
    // The approved admin contract permits 10-second exercises. Sixty local
    // steps are therefore required to fill the longest (10-minute) option.
    while (total < targetDurationSeconds && steps.length < 60) {
      final exercise = pool[cursor % pool.length];
      final remaining = targetDurationSeconds - total;
      final maxForStep = remaining < exercise.maxDurationSeconds
          ? remaining
          : exercise.maxDurationSeconds;
      final duration = remaining < exercise.minDurationSeconds
          ? exercise.minDurationSeconds
          : exercise.defaultDurationSeconds > maxForStep
          ? maxForStep
          : exercise.defaultDurationSeconds;
      steps.add(
        RoutineStep(
          exerciseId: exercise.id,
          durationSeconds: duration,
          position: steps.length,
        ),
      );
      total += duration;
      cursor += 1;
    }
    return steps;
  }

  static List<StretchExercise> _balanceByBodyPart(
    List<StretchExercise> exercises,
    Set<String> requestedBodyParts,
  ) {
    final availableParts = bodyParts.where(requestedBodyParts.contains);
    final buckets = <String, List<StretchExercise>>{
      for (final part in availableParts)
        part: exercises.where((exercise) => exercise.bodyPart == part).toList(),
    }..removeWhere((_, exercises) => exercises.isEmpty);
    if (buckets.length < 2) {
      return exercises;
    }

    final balanced = <StretchExercise>[];
    var index = 0;
    while (buckets.values.any((bucket) => index < bucket.length)) {
      for (final part in buckets.keys) {
        final bucket = buckets[part]!;
        if (index < bucket.length) {
          balanced.add(bucket[index]);
        }
      }
      index += 1;
    }
    return balanced;
  }

  static Set<String> _inferBodyParts(String text) {
    if (text.isEmpty) return const {};
    final aliases = <String, RegExp>{
      '목': RegExp(
        r'(?:^|[\s,./!?\(\)\[\]\{\}])목(?:$|[\s,./!?\(\)\[\]\{\}]|이|은|는|을|를|에|도|과|와|하고|이랑|쪽|주변|근처|뒤)|뒷목|목덜미',
      ),
      '어깨': RegExp(r'어깨|승모근'),
      '등': RegExp(
        r'(?:^|[\s,./!?\(\)\[\]\{\}])등(?:$|[\s,./!?\(\)\[\]\{\}]|이|은|는|을|를|에|도|과|와|하고|이랑|쪽|위|아래|주변|근처)|등판|등허리|날개뼈',
      ),
      '허리': RegExp(r'허리|옆구리'),
      '엉덩이': RegExp(r'엉덩이|골반'),
      '손목': RegExp(r'손목|타이핑|키보드|마우스'),
      '종아리': RegExp(r'종아리'),
      '발목': RegExp(r'발목'),
      '전신': RegExp(r'전신|온몸'),
    };
    return {
      for (final entry in aliases.entries)
        if (entry.value.hasMatch(text)) entry.key,
    };
  }

  static String? _inferPosture(String text) {
    if (RegExp(r'서서|일어서서|스탠딩').hasMatch(text)) return 'standing';
    if (RegExp(r'앉아서|의자|책상').hasMatch(text)) return 'seated';
    return null;
  }

  static bool _hasSafetyRisk(String text) {
    if (text.isEmpty) return false;
    final textWithoutExplicitNegations = _removeExplicitRiskNegations(text);
    return RegExp(
      r'(?:갑자기|갑작스[^\s,.!?]{0,6}).{0,12}(?:아프|통증|두통|어지|흉통)|'
      r'(?:심한|심하게|극심한?).{0,12}(?:통증|두통|어지)|'
      r'(?:가슴|흉부).{0,8}(?:아프|통증|조이|답답)|흉통|'
      r'호흡\s*곤란|숨(?:을|이)?\s*(?:못|안\s*쉬|쉴\s*수\s*없|차|가쁘)|'
      r'실신|기절|마비|감각(?:이|은)?\s*(?:저하|없|이상)|'
      r'(?:한쪽\s*)?힘이?\s*빠|근력\s*저하|골절|수술|탈구|'
      r'급성\s*외상|최근.{0,10}(?:크게\s*)?다(?:쳤|침)|임신|만성\s*질환|'
      r'재활|통증.{0,8}참',
      caseSensitive: false,
    ).hasMatch(textWithoutExplicitNegations);
  }

  static String _removeExplicitRiskNegations(String text) {
    var result = text;
    final patterns = <RegExp>[
      RegExp(
        r'(?:임신|수술|골절|탈구|마비|실신|기절|재활)(?:(?:이|가|은|는)?\s*(?:아니(?:에요|예요|고|다|지만)?|아닙니다|아님)|\s*한\s*적(?:이|도)?\s*없(?:어요|습니다|고|는|다)?|(?:이|가|은|는)?\s*없(?:어요|습니다|고|는|다)?)',
      ),
      RegExp(
        r'(?:가슴\s*(?:통증|아픔)|흉통|호흡\s*곤란|심한\s*(?:통증|두통|어지럼))(?:(?:이|가|은|는)?\s*(?:없(?:어요|습니다|고|는|다)?|아니(?:에요|예요|고|다)?|아닙니다))',
      ),
    ];
    for (final pattern in patterns) {
      result = result.replaceAll(pattern, ' ');
    }
    return result;
  }

  static String _buildTitle(
    List<String> selectedBodyParts,
    String? postureLabel,
  ) {
    if (selectedBodyParts.isNotEmpty) {
      return '${selectedBodyParts.join('·')} 기지개';
    }
    if (postureLabel != null) return '$postureLabel 가벼운 기지개';
    return '가볍게 전신 기지개';
  }

  static String _buildRationale({
    required List<String> bodyParts,
    required List<String> omittedBodyParts,
    required String? postureLabel,
    required String? requestedPostureLabel,
    required bool postureRelaxed,
  }) {
    if (omittedBodyParts.isNotEmpty || postureRelaxed) {
      final omissions = <String>[
        if (omittedBodyParts.isNotEmpty) '${omittedBodyParts.join('·')} 부위',
        if (postureRelaxed && requestedPostureLabel != null)
          '$requestedPostureLabel 할 수 있는 자세',
      ];
      final included = bodyParts.isEmpty
          ? '가장 가까운 검수 동작'
          : '${bodyParts.join('·')} 부위의 검수 동작';
      return '현재 카탈로그에서 ${omissions.join('와 ')} 조건은 이번 루틴에 포함하지 못해, $included으로 구성했어요.';
    }
    final conditions = <String>[
      if (bodyParts.isNotEmpty) '${bodyParts.join('·')} 부위',
      if (postureLabel != null) '$postureLabel 할 수 있는 자세',
    ];
    if (conditions.isEmpty) {
      return '운영자가 검수한 카탈로그에서 전신을 가볍게 움직이는 동작을 골랐어요.';
    }
    return '${conditions.join('와 ')}에 맞는 검수된 동작으로 구성했어요.';
  }
}
