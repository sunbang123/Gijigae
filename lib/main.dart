import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/gijigae_app.dart';
import 'core/database/app_database.dart';
import 'core/providers/app_providers.dart';
import 'features/stretch/data/sqflite_stretch_repository.dart';
import 'features/stretch/data/stretch_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final database = AppDatabase();
  final stretchRepository = SqfliteStretchRepository(database);
  final catalog = await AssetStretchCatalogLoader().load();
  await StretchCatalogSeeder(stretchRepository).seed(catalog);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        appDatabaseProvider.overrideWithValue(database),
      ],
      child: const GijigaeApp(),
    ),
  );
}
