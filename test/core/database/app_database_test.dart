import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/core/database/app_database.dart';
import 'package:gijigae/core/database/database_schema.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('새 데이터베이스가 최신 스키마와 초기 메타데이터를 만든다', () async {
    final appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(appDatabase.close);

    final db = await appDatabase.instance;
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final names = tables.map((row) => row['name']).toSet();

    expect(
      names,
      containsAll({
        'app_metadata',
        'stretch_exercises',
        'stretch_routines',
        'routine_steps',
        'stretch_sessions',
      }),
    );
    expect(await db.getVersion(), DatabaseSchema.currentVersion);
    expect(
      await db.query(
        'app_metadata',
        where: 'key = ?',
        whereArgs: ['catalog_seed_version'],
      ),
      [containsPair('value', '0')],
    );
  });

  test('버전 1 데이터베이스를 최신 버전으로 마이그레이션한다', () async {
    final tempDirectory = await Directory.systemTemp.createTemp(
      'gijigae_database_test_',
    );
    addTearDown(() => tempDirectory.delete(recursive: true));
    final databasePath =
        '${tempDirectory.path}${Platform.pathSeparator}test.db';

    final version1 = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) => DatabaseSchema.createVersion1(db),
      ),
    );
    await version1.close();

    final appDatabase = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: databasePath,
    );
    addTearDown(appDatabase.close);
    final migrated = await appDatabase.instance;
    final columns = await migrated.rawQuery(
      'PRAGMA table_info(stretch_sessions)',
    );

    expect(await migrated.getVersion(), DatabaseSchema.currentVersion);
    expect(
      columns.map((column) => column['name']),
      contains('completed_exercise_count'),
    );
    final exerciseColumns = await migrated.rawQuery(
      'PRAGMA table_info(stretch_exercises)',
    );
    expect(
      exerciseColumns.map((column) => column['name']),
      containsAll({
        'difficulty',
        'default_duration_seconds',
        'accessibility_label',
        'contraindications_json',
        'license_id',
        'source',
        'is_active',
      }),
    );
  });
}
