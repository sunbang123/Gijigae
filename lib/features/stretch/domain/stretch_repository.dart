import 'stretch_exercise.dart';
import 'stretch_routine.dart';
import 'stretch_session.dart';

abstract interface class StretchRepository {
  Future<void> saveExercise(StretchExercise exercise);

  Future<List<StretchExercise>> listExercises();

  Future<int> catalogSeedVersion();

  Future<void> replaceCatalog({
    required int seedVersion,
    required List<StretchExercise> exercises,
  });

  Future<void> saveRoutine(StretchRoutine routine);

  Future<StretchRoutine?> findRoutine(String id);

  Future<void> saveCompletedSession(StretchSession session);

  Future<List<StretchSession>> listSessions({DateTime? from, DateTime? until});

  Future<void> clearUserData();
}
