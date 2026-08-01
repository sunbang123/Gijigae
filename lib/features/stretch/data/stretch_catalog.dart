import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/stretch_exercise.dart';
import '../domain/stretch_repository.dart';

class StretchCatalog {
  const StretchCatalog({
    required this.catalogId,
    required this.schemaVersion,
    required this.licenseId,
    required this.source,
    required this.exercises,
  });

  final String catalogId;
  final int schemaVersion;
  final String licenseId;
  final String source;
  final List<StretchExercise> exercises;
}

class AssetStretchCatalogLoader {
  AssetStretchCatalogLoader({AssetBundle? bundle})
    : bundle = bundle ?? rootBundle;

  static const catalogPath = 'assets/catalog/stretch_catalog.v1.json';
  static final _idPattern = RegExp(r'^stretch_[a-z0-9_]+$');

  final AssetBundle bundle;

  Future<StretchCatalog> load() async {
    final root = _asMap(jsonDecode(await bundle.loadString(catalogPath)));
    final catalog = StretchCatalog(
      catalogId: _requiredString(root, 'catalogId'),
      schemaVersion: _requiredInt(root, 'schemaVersion'),
      licenseId: _requiredString(root, 'licenseId'),
      source: _requiredString(root, 'source'),
      exercises: List<Map<String, Object?>>.from(
        (root['exercises'] as List).map(_asMap),
      ).map(_exerciseFromJson).toList(growable: false),
    );
    await _validate(catalog);
    return catalog;
  }

  StretchExercise _exerciseFromJson(Map<String, Object?> json) {
    return StretchExercise(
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
      contraindications: List<String>.unmodifiable(
        (json['contraindications']! as List).cast<String>(),
      ),
      assetPath: _requiredString(json, 'assetPath'),
      licenseId: _requiredString(json, 'licenseId'),
      source: _requiredString(json, 'source'),
    );
  }

  Future<void> _validate(StretchCatalog catalog) async {
    if (catalog.catalogId != 'gijigae-core' || catalog.schemaVersion != 1) {
      throw const FormatException('지원하지 않는 스트레칭 카탈로그입니다.');
    }
    if (catalog.exercises.length < 20) {
      throw const FormatException('스트레칭 동작은 최소 20개여야 합니다.');
    }

    final ids = <String>{};
    final paths = <String>{};
    for (final exercise in catalog.exercises) {
      if (!_idPattern.hasMatch(exercise.id) || !ids.add(exercise.id)) {
        throw FormatException('동작 ID가 유효하지 않거나 중복됩니다: ${exercise.id}');
      }
      final expectedPath = 'assets/lottie/${exercise.id}.json';
      if (exercise.assetPath != expectedPath ||
          !paths.add(exercise.assetPath)) {
        throw FormatException('에셋 경로가 ID와 1:1로 일치하지 않습니다: ${exercise.id}');
      }
      if (exercise.minDurationSeconds <= 0 ||
          exercise.defaultDurationSeconds < exercise.minDurationSeconds ||
          exercise.defaultDurationSeconds > exercise.maxDurationSeconds) {
        throw FormatException('동작 시간 범위가 유효하지 않습니다: ${exercise.id}');
      }
      if (exercise.contraindications.isEmpty ||
          exercise.licenseId != catalog.licenseId ||
          exercise.source != catalog.source) {
        throw FormatException('안전 또는 출처 메타데이터가 유효하지 않습니다: ${exercise.id}');
      }
      final animation = _asMap(
        jsonDecode(await bundle.loadString(exercise.assetPath)),
      );
      if (animation['v'] == null ||
          animation['layers'] is! List ||
          (animation['layers']! as List).isEmpty) {
        throw FormatException('Lottie JSON이 유효하지 않습니다: ${exercise.id}');
      }
    }
  }

  static Map<String, Object?> _asMap(Object? value) {
    if (value is! Map) {
      throw const FormatException('JSON 객체가 필요합니다.');
    }
    return value.cast<String, Object?>();
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$key 값이 필요합니다.');
    }
    return value;
  }

  static int _requiredInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is! int) {
      throw FormatException('$key 정수 값이 필요합니다.');
    }
    return value;
  }
}

class StretchCatalogSeeder {
  const StretchCatalogSeeder(this.repository);

  final StretchRepository repository;

  Future<bool> seed(StretchCatalog catalog) async {
    if (await repository.catalogSeedVersion() >= catalog.schemaVersion) {
      return false;
    }
    await repository.replaceCatalog(
      seedVersion: catalog.schemaVersion,
      exercises: catalog.exercises,
    );
    return true;
  }
}
