import 'package:gijigae/features/stretch/data/stretch_catalog.dart';
import 'package:gijigae/features/stretch/domain/stretch_exercise.dart';

StretchCatalog buildTestStretchCatalog() {
  return StretchCatalog(
    catalogId: 'gijigae-core',
    schemaVersion: 1,
    licenseId: 'project-owned',
    source: 'generated-in-repository',
    exercises: [
      _exercise('wrist_left', '왼쪽 손목 늘리기', '손목', 'seated'),
      _exercise('wrist_right', '오른쪽 손목 늘리기', '손목', 'seated'),
      _exercise('ankle', '앉아서 발목 돌리기', '발목', 'seated'),
      _exercise('neck', '턱 당기기', '목', 'seated'),
      _exercise('shoulder', '어깨 돌리기', '어깨', 'seated'),
      _exercise('back', '등 위쪽 밀어내기', '등', 'seated'),
      _exercise('calf_left', '왼쪽 종아리 늘리기', '종아리', 'standing'),
      _exercise('calf_right', '오른쪽 종아리 늘리기', '종아리', 'standing'),
      _exercise('overhead', '전신 위로 뻗기', '전신', 'standing'),
    ],
  );
}

StretchExercise buildTestStretchExercise({
  required String id,
  required String name,
  required String bodyPart,
  required String posture,
  int defaultDurationSeconds = 20,
  int minDurationSeconds = 10,
  int maxDurationSeconds = 30,
}) {
  return StretchExercise(
    id: 'stretch_test_$id',
    name: name,
    bodyPart: bodyPart,
    posture: posture,
    difficulty: 'easy',
    defaultDurationSeconds: defaultDurationSeconds,
    minDurationSeconds: minDurationSeconds,
    maxDurationSeconds: maxDurationSeconds,
    instructions: '$name 동작을 천천히 수행하세요.',
    safetyNote: '불편하면 즉시 중단하세요.',
    accessibilityLabel: '$name 안내',
    contraindications: const ['급성 통증'],
    assetPath: 'assets/lottie/stretch_test_$id.json',
    licenseId: 'project-owned',
    source: 'generated-in-repository',
  );
}

StretchExercise _exercise(
  String id,
  String name,
  String bodyPart,
  String posture,
) {
  return buildTestStretchExercise(
    id: id,
    name: name,
    bodyPart: bodyPart,
    posture: posture,
  );
}
