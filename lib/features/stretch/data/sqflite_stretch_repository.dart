import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/stretch_exercise.dart';
import '../domain/stretch_repository.dart';
import '../domain/stretch_routine.dart';
import '../domain/stretch_session.dart';

class SqfliteStretchRepository implements StretchRepository {
  SqfliteStretchRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<void> saveExercise(StretchExercise exercise) async {
    final db = await _appDatabase.instance;
    final values = {...exercise.toMap(), 'is_active': 1};
    final updated = await db.update(
      'stretch_exercises',
      values,
      where: 'id = ?',
      whereArgs: [exercise.id],
    );
    if (updated == 0) {
      await db.insert('stretch_exercises', values);
    }
  }

  @override
  Future<List<StretchExercise>> listExercises() async {
    final db = await _appDatabase.instance;
    final rows = await db.query(
      'stretch_exercises',
      where: 'is_active = 1',
      orderBy: 'name ASC',
    );
    return rows.map(StretchExercise.fromMap).toList(growable: false);
  }

  @override
  Future<int> catalogSeedVersion() async {
    final db = await _appDatabase.instance;
    final rows = await db.query(
      'app_metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['catalog_seed_version'],
      limit: 1,
    );
    return rows.isEmpty
        ? 0
        : int.tryParse(rows.single['value']! as String) ?? 0;
  }

  @override
  Future<void> replaceCatalog({
    required int seedVersion,
    required List<StretchExercise> exercises,
  }) async {
    final db = await _appDatabase.instance;
    await db.transaction((transaction) async {
      await transaction.update('stretch_exercises', {'is_active': 0});
      for (final exercise in exercises) {
        final values = {...exercise.toMap(), 'is_active': 1};
        final updated = await transaction.update(
          'stretch_exercises',
          values,
          where: 'id = ?',
          whereArgs: [exercise.id],
        );
        if (updated == 0) {
          await transaction.insert('stretch_exercises', values);
        }
      }
      await transaction.insert('app_metadata', {
        'key': 'catalog_seed_version',
        'value': '$seedVersion',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  @override
  Future<void> saveRoutine(StretchRoutine routine) async {
    final db = await _appDatabase.instance;
    await db.transaction((transaction) async {
      await transaction.insert('stretch_routines', {
        'id': routine.id,
        'title': routine.title,
        'source': routine.source.name,
        'rationale': routine.rationale,
        'created_at_utc': routine.createdAt.toUtc().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await transaction.delete(
        'routine_steps',
        where: 'routine_id = ?',
        whereArgs: [routine.id],
      );
      for (final step in routine.steps) {
        await transaction.insert('routine_steps', {
          'routine_id': routine.id,
          'exercise_id': step.exerciseId,
          'position': step.position,
          'duration_seconds': step.durationSeconds,
        });
      }
    });
  }

  @override
  Future<StretchRoutine?> findRoutine(String id) async {
    final db = await _appDatabase.instance;
    final routineRows = await db.query(
      'stretch_routines',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (routineRows.isEmpty) {
      return null;
    }

    final stepRows = await db.query(
      'routine_steps',
      where: 'routine_id = ?',
      whereArgs: [id],
      orderBy: 'position ASC',
    );
    final row = routineRows.single;
    return StretchRoutine(
      id: row['id']! as String,
      title: row['title']! as String,
      source: RoutineSource.values.byName(row['source']! as String),
      rationale: row['rationale'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at_utc']! as int,
        isUtc: true,
      ),
      steps: stepRows
          .map(
            (step) => RoutineStep(
              exerciseId: step['exercise_id']! as String,
              durationSeconds: step['duration_seconds']! as int,
              position: step['position']! as int,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<void> saveCompletedSession(StretchSession session) async {
    final db = await _appDatabase.instance;
    await db.insert(
      'stretch_sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<List<StretchSession>> listSessions({
    DateTime? from,
    DateTime? until,
  }) async {
    final clauses = <String>[];
    final arguments = <Object?>[];
    if (from != null) {
      clauses.add('completed_at_utc >= ?');
      arguments.add(from.toUtc().millisecondsSinceEpoch);
    }
    if (until != null) {
      clauses.add('completed_at_utc < ?');
      arguments.add(until.toUtc().millisecondsSinceEpoch);
    }

    final db = await _appDatabase.instance;
    final rows = await db.query(
      'stretch_sessions',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'completed_at_utc DESC',
    );
    return rows.map(StretchSession.fromMap).toList(growable: false);
  }

  @override
  Future<void> clearUserData() async {
    final db = await _appDatabase.instance;
    await db.transaction((transaction) async {
      await transaction.delete('stretch_sessions');
      await transaction.delete(
        'stretch_routines',
        where: 'source = ?',
        whereArgs: [RoutineSource.ai.name],
      );
    });
  }
}
