class AdminStretchDraftRequest {
  const AdminStretchDraftRequest({
    required this.prompt,
    required this.bodyPart,
    required this.posture,
    required this.targetDurationSeconds,
  });

  final String prompt;
  final String bodyPart;
  final String posture;
  final int targetDurationSeconds;

  List<String> validationErrors() {
    final errors = <String>[];
    final trimmedPrompt = prompt.trim();
    if (trimmedPrompt.length < 10 || trimmedPrompt.length > 500) {
      errors.add('초안 요청은 10~500자로 입력해야 합니다.');
    }
    if (!AdminStretchDraft.supportedBodyParts.contains(bodyPart)) {
      errors.add('지원하지 않는 신체 부위입니다.');
    }
    if (posture != 'seated' && posture != 'standing') {
      errors.add('앉거나 선 자세만 지원합니다.');
    }
    if (targetDurationSeconds < 10 || targetDurationSeconds > 60) {
      errors.add('목표 시간은 10~60초여야 합니다.');
    }
    return List.unmodifiable(errors);
  }

  Map<String, Object?> toJson() => {
    'prompt': prompt.trim(),
    'bodyPart': bodyPart,
    'posture': posture,
    'targetDurationSeconds': targetDurationSeconds,
  };
}

class AdminStretchDraft {
  const AdminStretchDraft({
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
    required this.source,
  });

  static final idPattern = RegExp(r'^stretch_[a-z0-9_]{3,64}$');
  static final assetPathPattern = RegExp(
    r'^assets/lottie/stretch_[a-z0-9_]+\.json$',
  );
  static const supportedBodyParts = {
    '목',
    '어깨',
    '등',
    '허리',
    '엉덩이',
    '손목',
    '종아리',
    '발목',
    '전신',
  };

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
  final String source;

  List<String> validationErrors() {
    final errors = <String>[];
    if (!idPattern.hasMatch(id)) {
      errors.add('ID는 stretch_로 시작하는 영문 소문자 형식이어야 합니다.');
    }
    final trimmedName = name.trim();
    if (trimmedName.length < 2 || trimmedName.length > 40) {
      errors.add('동작 이름은 2~40자여야 합니다.');
    }
    if (!supportedBodyParts.contains(bodyPart)) {
      errors.add('지원하지 않는 신체 부위입니다.');
    }
    if (posture != 'seated' && posture != 'standing') {
      errors.add('앉거나 선 자세만 지원합니다.');
    }
    if (difficulty != 'gentle') {
      errors.add('검수 전 초안은 가벼운 난이도만 허용합니다.');
    }
    if (minDurationSeconds < 10 ||
        maxDurationSeconds > 60 ||
        defaultDurationSeconds < minDurationSeconds ||
        defaultDurationSeconds > maxDurationSeconds) {
      errors.add('시간은 10~60초이며 기본값은 최소·최대 범위 안이어야 합니다.');
    }
    final trimmedInstructions = instructions.trim();
    if (trimmedInstructions.length < 10 || trimmedInstructions.length > 240) {
      errors.add('동작 설명은 10~240자여야 합니다.');
    } else if (!RegExp(r'천천히|부드럽게').hasMatch(trimmedInstructions)) {
      errors.add('동작 설명에는 천천히 또는 부드럽게 수행하는 안내가 필요합니다.');
    }
    final trimmedSafetyNote = safetyNote.trim();
    if (trimmedSafetyNote.length < 10 || trimmedSafetyNote.length > 200) {
      errors.add('안전 안내는 10~200자여야 합니다.');
    } else if (!RegExp(r'통증|불편').hasMatch(trimmedSafetyNote) ||
        !trimmedSafetyNote.contains('중단')) {
      errors.add('안전 안내에는 통증 또는 불편 시 중단 문구가 필요합니다.');
    }
    final trimmedAccessibilityLabel = accessibilityLabel.trim();
    if (trimmedAccessibilityLabel.length < 10 ||
        trimmedAccessibilityLabel.length > 200) {
      errors.add('접근성 설명은 10~200자여야 합니다.');
    }
    final trimmedContraindications = contraindications
        .map((item) => item.trim())
        .toList(growable: false);
    if (trimmedContraindications.isEmpty ||
        trimmedContraindications.length > 4) {
      errors.add('금기 사항은 1~4개여야 합니다.');
    } else if (trimmedContraindications.any(
      (item) => item.length < 3 || item.length > 100,
    )) {
      errors.add('각 금기 사항은 3~100자여야 합니다.');
    } else if (trimmedContraindications.toSet().length !=
        trimmedContraindications.length) {
      errors.add('중복된 금기 사항을 제거해 주세요.');
    }
    if (!assetPathPattern.hasMatch(assetPath)) {
      errors.add('검수할 Lottie JSON 에셋 경로가 필요합니다.');
    }
    return List.unmodifiable(errors);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'bodyPart': bodyPart,
    'posture': posture,
    'difficulty': difficulty,
    'defaultDurationSeconds': defaultDurationSeconds,
    'minDurationSeconds': minDurationSeconds,
    'maxDurationSeconds': maxDurationSeconds,
    'instructions': instructions,
    'safetyNote': safetyNote,
    'accessibilityLabel': accessibilityLabel,
    'contraindications': contraindications,
    'assetPath': assetPath,
    'source': source,
  };

  factory AdminStretchDraft.fromJson(Map<String, Object?> json) {
    final draft = AdminStretchDraft(
      id: _requiredString(json, 'id'),
      name: _requiredString(json, 'name'),
      bodyPart: _requiredString(json, 'bodyPart'),
      posture: _requiredString(json, 'posture'),
      difficulty: _requiredString(json, 'difficulty'),
      defaultDurationSeconds: _requiredInt(json, 'defaultDurationSeconds'),
      minDurationSeconds: _requiredInt(json, 'minDurationSeconds'),
      maxDurationSeconds: _requiredInt(json, 'maxDurationSeconds'),
      instructions: _requiredString(json, 'instructions'),
      safetyNote: _requiredString(json, 'safetyNote'),
      accessibilityLabel: _requiredString(json, 'accessibilityLabel'),
      contraindications: _requiredStringList(json, 'contraindications'),
      assetPath: _requiredString(json, 'assetPath'),
      source: _requiredString(json, 'source'),
    );
    final errors = draft.validationErrors();
    if (errors.isNotEmpty) {
      throw FormatException(errors.join(' '));
    }
    return draft;
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$key 문자열 값이 필요합니다.');
    }
    return value.trim();
  }

  static int _requiredInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! int) throw FormatException('$key 정수 값이 필요합니다.');
    return value;
  }

  static List<String> _requiredStringList(
    Map<String, Object?> json,
    String key,
  ) {
    final value = json[key];
    if (value is! List ||
        value.isEmpty ||
        value.any((item) => item is! String)) {
      throw FormatException('$key 문자열 배열이 필요합니다.');
    }
    return List<String>.unmodifiable(
      value.cast<String>().map((item) => item.trim()),
    );
  }
}
