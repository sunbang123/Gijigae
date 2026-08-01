import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/core/database/app_database.dart';
import 'package:gijigae/features/stretch/data/sqflite_stretch_repository.dart';
import 'package:gijigae/features/stretch/domain/stretch_exercise.dart';
import 'package:gijigae/features/stretch/domain/stretch_routine.dart';
import 'package:gijigae/features/stretch/domain/stretch_session.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('동작, 루틴, 완료 기록을 저장하고 조회한다', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final repository = SqfliteStretchRepository(database);

    const exercise = StretchExercise(
      id: 'stretch_neck_01',
      name: '목 옆 늘리기',
      bodyPart: '목',
      posture: '앉아서',
      difficulty: 'gentle',
      defaultDurationSeconds: 20,
      minDurationSeconds: 10,
      maxDurationSeconds: 30,
      instructions: '등을 세우고 고개를 천천히 옆으로 기울입니다.',
      safetyNote: '통증이나 저림이 느껴지면 즉시 중단하세요.',
      accessibilityLabel: '앉아서 목을 천천히 옆으로 기울입니다.',
      contraindications: ['급성 목 통증'],
      assetPath: 'assets/lottie/stretch_neck_01.json',
      licenseId: 'project-owned',
      source: 'generated-in-repository',
    );
    await repository.saveExercise(exercise);

    final routine = StretchRoutine(
      id: 'routine-1',
      title: '3분 목 휴식',
      source: RoutineSource.preset,
      createdAt: DateTime.utc(2026, 8, 1),
      steps: const [
        RoutineStep(
          exerciseId: 'stretch_neck_01',
          durationSeconds: 20,
          position: 0,
        ),
      ],
    );
    await repository.saveRoutine(routine);

    final session = StretchSession(
      id: 'session-1',
      routineId: routine.id,
      routineTitle: routine.title,
      source: routine.source,
      startedAt: DateTime.utc(2026, 8, 1, 0, 0),
      completedAt: DateTime.utc(2026, 8, 1, 0, 3),
      totalDurationSeconds: 180,
      completedExerciseCount: 1,
      bodyParts: const {'목'},
    );
    await repository.saveCompletedSession(session);
    await repository.saveCompletedSession(session);

    expect((await repository.listExercises()).single.id, exercise.id);
    expect(
      (await repository.findRoutine(routine.id))!.steps.single.position,
      0,
    );
    expect((await repository.listSessions()).single.id, session.id);
  });
}
