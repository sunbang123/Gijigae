import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/stretch/data/routine_response_validator.dart';
import 'package:gijigae/features/stretch/data/stretch_catalog.dart';
import 'package:gijigae/features/stretch/domain/routine_generation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StretchCatalog catalog;
  late RoutineResponseValidator validator;

  setUpAll(() async {
    catalog = await AssetStretchCatalogLoader().load();
    validator = RoutineResponseValidator(
      catalog,
      clock: () => DateTime.utc(2026, 8, 1),
    );
  });

  test('허용 ID와 시간 범위의 AI 루틴만 도메인 객체로 변환한다', () {
    final response = _validResponse(catalog);

    final result = validator.parse(response, targetDurationSeconds: 180);

    expect(result, isA<RoutineReady>());
    final ready = result as RoutineReady;
    expect(ready.routine.steps, hasLength(9));
    expect(ready.totalDurationSeconds, 180);
    expect(ready.usedFallback, isFalse);
    expect(ready.routine.createdAt, DateTime.utc(2026, 8, 1));
  });

  test('미등록 ID와 동작별 범위 밖 시간은 앱에서도 거절한다', () {
    final unknown = _validResponse(catalog);
    (unknown['exercises']! as List<Object?>)[0] = {
      'exerciseId': 'stretch_admin_override',
      'durationSeconds': 20,
    };
    expect(
      () => validator.parse(unknown, targetDurationSeconds: 180),
      throwsFormatException,
    );

    final outOfRange = _validResponse(catalog);
    (outOfRange['exercises']! as List<Object?>)[0] = {
      'exerciseId': catalog.exercises.first.id,
      'durationSeconds': 999,
    };
    expect(
      () => validator.parse(outOfRange, targetDurationSeconds: 180),
      throwsFormatException,
    );
  });

  test('서버 총시간 불일치와 마크업은 플레이어 진입 전에 거절한다', () {
    final wrongTotal = _validResponse(catalog)..['totalDurationSeconds'] = 999;
    expect(
      () => validator.parse(wrongTotal, targetDurationSeconds: 180),
      throwsFormatException,
    );

    final markup = _validResponse(catalog)
      ..['rationale'] = '[외부 링크](https://example.com)';
    expect(
      () => validator.parse(markup, targetDurationSeconds: 180),
      throwsFormatException,
    );
  });

  test('위험 입력 차단 응답은 루틴 없이 안전 안내로 변환한다', () {
    final result = validator.parse({
      'status': 'blocked',
      'code': 'SAFETY_BLOCKED',
      'message': '지금은 스트레칭을 추천하기 어렵습니다. 움직임을 멈추세요.',
      'catalogSchemaVersion': catalog.schemaVersion,
    }, targetDurationSeconds: 180);

    expect(result, isA<RoutineBlocked>());
    expect((result as RoutineBlocked).message, contains('움직임을 멈추세요'));
  });
}

Map<String, Object?> _validResponse(StretchCatalog catalog) {
  return {
    'status': 'routine',
    'source': 'ai',
    'routineId': 'routine_test_001',
    'title': '가벼운 기지개',
    'rationale': '선호한 부위를 편안한 범위에서 움직이도록 구성했습니다.',
    'exercises': catalog.exercises
        .take(9)
        .map((exercise) => {'exerciseId': exercise.id, 'durationSeconds': 20})
        .toList(),
    'totalDurationSeconds': 180,
    'safetyNotice': '통증이나 불편함이 생기면 즉시 중단하세요.',
    'catalogSchemaVersion': catalog.schemaVersion,
  };
}
