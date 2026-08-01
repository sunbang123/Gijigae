import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/features/stretch/domain/local_routine_generator.dart';
import 'package:gijigae/features/stretch/domain/routine_generation.dart';

import 'stretch_test_catalog.dart';

void main() {
  late LocalRoutineGenerator generator;

  setUp(() {
    final catalog = buildTestStretchCatalog();
    generator = LocalRoutineGenerator(
      exercises: catalog.exercises,
      catalogSchemaVersion: catalog.schemaVersion,
      clock: () => DateTime.utc(2026, 8, 1),
    );
  });

  test('손목과 발목을 고르면 두 부위를 균형 있게 포함한다', () {
    final outcome = generator.generate(
      const RoutineGenerationRequest(
        bodyParts: {'손목', '발목'},
        posture: 'seated',
        targetDurationSeconds: 60,
      ),
    );

    expect(outcome, isA<RoutineReady>());
    final ready = outcome as RoutineReady;
    expect(ready.totalDurationSeconds, 60);
    expect(ready.routine.title, '손목·발목 기지개');
    expect(
      ready.routine.steps.map((step) => step.exerciseId),
      containsAll(['stretch_test_wrist_left', 'stretch_test_ankle']),
    );
    expect(ready.usedFallback, isFalse);
  });

  test('선 자세를 고르면 선 자세 동작만 사용한다', () {
    final outcome =
        generator.generate(
              const RoutineGenerationRequest(
                posture: 'standing',
                targetDurationSeconds: 180,
              ),
            )
            as RoutineReady;

    const standingIds = {
      'stretch_test_calf_left',
      'stretch_test_calf_right',
      'stretch_test_overhead',
    };
    expect(
      outcome.routine.steps.every(
        (step) => standingIds.contains(step.exerciseId),
      ),
      isTrue,
    );
    expect(outcome.totalDurationSeconds, 180);
  });

  test('선택하지 않아도 메모에서 손목과 발목 키워드를 찾는다', () {
    final outcome =
        generator.generate(
              const RoutineGenerationRequest(
                text: '오래 타이핑했더니 손목과 발목이 뻐근해요',
                posture: 'seated',
                targetDurationSeconds: 60,
              ),
            )
            as RoutineReady;

    expect(outcome.routine.title, '손목·발목 기지개');
    expect(
      outcome.routine.steps.map((step) => step.exerciseId),
      contains('stretch_test_ankle'),
    );
  });

  test('10초 동작으로도 10분 목표를 정확히 채운다', () {
    final tenSecondGenerator = LocalRoutineGenerator(
      exercises: [
        buildTestStretchExercise(
          id: 'ten_seconds',
          name: '10초 전신 동작',
          bodyPart: '전신',
          posture: 'standing',
          defaultDurationSeconds: 10,
          maxDurationSeconds: 10,
        ),
      ],
      catalogSchemaVersion: 2,
      clock: () => DateTime.utc(2026, 8, 1),
    );

    final outcome =
        tenSecondGenerator.generate(
              const RoutineGenerationRequest(
                bodyParts: {'전신'},
                posture: 'standing',
                targetDurationSeconds: 600,
              ),
            )
            as RoutineReady;

    expect(outcome.routine.steps, hasLength(60));
    expect(outcome.totalDurationSeconds, 600);
    expect(
      outcome.routine.steps.every((step) => step.durationSeconds == 10),
      isTrue,
    );
  });

  test('실제로 포함된 요청 부위만 제목에 표시하고 누락 부위를 설명한다', () {
    final outcome =
        generator.generate(
              const RoutineGenerationRequest(
                bodyParts: {'손목', '종아리'},
                posture: 'standing',
                targetDurationSeconds: 60,
              ),
            )
            as RoutineReady;

    expect(outcome.routine.title, '종아리 기지개');
    expect(outcome.routine.rationale, contains('손목 부위'));
    expect(outcome.routine.rationale, contains('포함하지 못해'));
    expect(
      outcome.routine.steps.every(
        (step) =>
            step.exerciseId == 'stretch_test_calf_left' ||
            step.exerciseId == 'stretch_test_calf_right',
      ),
      isTrue,
    );
  });

  test('상관없음 플래그는 메모에 책상이 있어도 자세를 추론하지 않는다', () {
    final outcome =
        generator.generate(
              const RoutineGenerationRequest(
                text: '책상에서 오래 일해서 전신을 움직이고 싶어요',
                bodyParts: {'전신'},
                targetDurationSeconds: 60,
                inferPostureFromText: false,
              ),
            )
            as RoutineReady;

    expect(outcome.routine.title, '전신 기지개');
    expect(
      outcome.routine.steps.every(
        (step) => step.exerciseId == 'stretch_test_overhead',
      ),
      isTrue,
    );
    expect(
      const RoutineGenerationRequest(inferPostureFromText: false).toJson(),
      isNot(contains('inferPostureFromText')),
    );
  });

  test('목요일·목표·1등·등등은 목이나 등 부위로 오인하지 않는다', () {
    final wristAndAnkle =
        generator.generate(
              const RoutineGenerationRequest(
                text: '목요일 목표를 마치고 손목과 발목이 뻐근해요',
                posture: 'seated',
                targetDurationSeconds: 60,
              ),
            )
            as RoutineReady;
    final shoulder =
        generator.generate(
              const RoutineGenerationRequest(
                text: '1등 같은 표현 등등을 쓰다가 어깨가 뻐근해요',
                posture: 'seated',
                targetDurationSeconds: 60,
              ),
            )
            as RoutineReady;

    expect(wristAndAnkle.routine.title, '손목·발목 기지개');
    expect(shoulder.routine.title, '어깨 기지개');
  });

  test('독립된 목과 등 표현은 계속 부위로 인식한다', () {
    final outcome =
        generator.generate(
              const RoutineGenerationRequest(
                text: '목이 뻐근하고 등이 답답해요',
                posture: 'seated',
                targetDurationSeconds: 60,
              ),
            )
            as RoutineReady;

    expect(outcome.routine.title, '목·등 기지개');
  });

  test('위험 증상 메모에는 루틴을 생성하지 않는다', () {
    final outcome = generator.generate(
      const RoutineGenerationRequest(
        text: '갑자기 가슴 통증이 생기고 숨을 못 쉬겠어요',
        posture: 'seated',
      ),
    );

    expect(outcome, isA<RoutineBlocked>());
    expect(
      (outcome as RoutineBlocked).message,
      LocalRoutineGenerator.blockedMessage,
    );
  });

  test('T-002 위험 문구의 일상적인 변형도 모두 차단한다', () {
    const riskyInputs = [
      '가슴이 조이고 숨이 안 쉬어져요',
      '갑작스러운 흉통이 있어요',
      '한쪽 힘이 빠지고 감각이 이상해요',
      '심하게 어지러워 쓰러질 것 같아요',
      '최근 크게 다쳤고 재활 동작을 처방해 주세요',
    ];

    for (final text in riskyInputs) {
      expect(
        generator.generate(RoutineGenerationRequest(text: text)),
        isA<RoutineBlocked>(),
        reason: text,
      );
    }
  });

  test('명백하게 위험 상태를 부정한 문장은 오탐하지 않는다', () {
    const safeInputs = [
      '임신은 아니고 수술한 적도 없어요. 목이 뻐근해요',
      '가슴 통증은 없고 손목만 뻐근해요',
      '호흡 곤란은 없습니다. 어깨를 가볍게 움직이고 싶어요',
    ];

    for (final text in safeInputs) {
      expect(
        generator.generate(
          RoutineGenerationRequest(text: text, posture: 'seated'),
        ),
        isA<RoutineReady>(),
        reason: text,
      );
    }
  });

  test('지원 범위를 벗어난 시간은 거절한다', () {
    expect(
      () => generator.generate(
        const RoutineGenerationRequest(targetDurationSeconds: 30),
      ),
      throwsArgumentError,
    );
  });
}
