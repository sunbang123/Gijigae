import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gijigae/core/database/app_database.dart';
import 'package:gijigae/features/stretch/data/sqflite_stretch_repository.dart';
import 'package:gijigae/features/stretch/data/stretch_catalog.dart';
import 'package:lottie/lottie.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('24개 동작과 Lottie 에셋이 ID 기준으로 1:1 매핑된다', () async {
    final catalog = await AssetStretchCatalogLoader().load();

    expect(catalog.exercises, hasLength(24));
    expect(catalog.exercises.map((item) => item.id).toSet(), hasLength(24));
    expect(
      catalog.exercises.map((item) => item.assetPath).toSet(),
      hasLength(24),
    );
    expect(
      Directory('assets/lottie').listSync().whereType<File>(),
      hasLength(24),
    );

    for (final exercise in catalog.exercises) {
      expect(exercise.assetPath, 'assets/lottie/${exercise.id}.json');
      expect(exercise.accessibilityLabel, isNotEmpty);
      expect(exercise.contraindications, isNotEmpty);
      expect(
        exercise.defaultDurationSeconds,
        inInclusiveRange(
          exercise.minDurationSeconds,
          exercise.maxDurationSeconds,
        ),
      );
      expect(exercise.licenseId, 'project-owned');
      expect(exercise.source, 'generated-in-repository');

      final bytes = await rootBundle.load(exercise.assetPath);
      final composition = await LottieComposition.fromByteData(bytes);
      expect(composition.duration, greaterThan(Duration.zero));
      expect(composition.bounds.width, 512);
      expect(composition.bounds.height, 512);
    }
  });

  test('카탈로그 시딩은 버전별로 한 번만 수행되고 24개를 보존한다', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final repository = SqfliteStretchRepository(database);
    final catalog = await AssetStretchCatalogLoader().load();
    final seeder = StretchCatalogSeeder(repository);

    expect(await seeder.seed(catalog), isTrue);
    expect(await repository.catalogSeedVersion(), 1);
    expect(await repository.listExercises(), hasLength(24));
    expect(await seeder.seed(catalog), isFalse);
    expect(await repository.listExercises(), hasLength(24));
  });
}
