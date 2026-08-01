import 'package:sqflite/sqflite.dart';

abstract final class DatabaseSchema {
  static const currentVersion = 3;

  static Future<void> createVersion1(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE app_metadata (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE stretch_exercises (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        body_part TEXT NOT NULL,
        posture TEXT NOT NULL,
        min_duration_seconds INTEGER NOT NULL,
        max_duration_seconds INTEGER NOT NULL,
        instructions TEXT NOT NULL,
        safety_note TEXT NOT NULL,
        asset_path TEXT NOT NULL,
        CHECK (min_duration_seconds > 0),
        CHECK (max_duration_seconds >= min_duration_seconds)
      )
    ''');
    await db.execute('''
      CREATE TABLE stretch_routines (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        source TEXT NOT NULL CHECK (source IN ('ai', 'preset')),
        rationale TEXT,
        created_at_utc INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE routine_steps (
        routine_id TEXT NOT NULL,
        exercise_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        duration_seconds INTEGER NOT NULL CHECK (duration_seconds > 0),
        PRIMARY KEY (routine_id, position),
        FOREIGN KEY (routine_id) REFERENCES stretch_routines(id) ON DELETE CASCADE,
        FOREIGN KEY (exercise_id) REFERENCES stretch_exercises(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE stretch_sessions (
        id TEXT PRIMARY KEY,
        routine_id TEXT NOT NULL,
        routine_title TEXT NOT NULL,
        source TEXT NOT NULL CHECK (source IN ('ai', 'preset')),
        started_at_utc INTEGER NOT NULL,
        completed_at_utc INTEGER NOT NULL,
        total_duration_seconds INTEGER NOT NULL CHECK (total_duration_seconds > 0),
        body_parts_json TEXT NOT NULL
      )
    ''');
    await db.insert('app_metadata', {
      'key': 'catalog_seed_version',
      'value': '0',
    });
  }

  static Future<void> migrate(
    DatabaseExecutor db,
    int fromVersion,
    int toVersion,
  ) async {
    if (fromVersion < 2 && toVersion >= 2) {
      await db.execute('''
        ALTER TABLE stretch_sessions
        ADD COLUMN completed_exercise_count INTEGER NOT NULL DEFAULT 0
      ''');
    }
    if (fromVersion < 3 && toVersion >= 3) {
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN difficulty TEXT NOT NULL DEFAULT 'gentle'
      ''');
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN default_duration_seconds INTEGER NOT NULL DEFAULT 20
      ''');
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN accessibility_label TEXT NOT NULL DEFAULT ''
      ''');
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN contraindications_json TEXT NOT NULL DEFAULT '[]'
      ''');
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN license_id TEXT NOT NULL DEFAULT 'project-owned'
      ''');
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN source TEXT NOT NULL DEFAULT 'generated-in-repository'
      ''');
      await db.execute('''
        ALTER TABLE stretch_exercises
        ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1
      ''');
    }
  }
}
