import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/settings/data/shared_preferences_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';
import '../../features/stretch/data/sqflite_stretch_repository.dart';
import '../../features/stretch/domain/stretch_repository.dart';
import '../database/app_database.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('SharedPreferences must be overridden during app startup.');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SharedPreferencesSettingsRepository(
    ref.watch(sharedPreferencesProvider),
  );
});

final stretchRepositoryProvider = Provider<StretchRepository>((ref) {
  return SqfliteStretchRepository(ref.watch(appDatabaseProvider));
});
