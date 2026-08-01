import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'database_schema.dart';

class AppDatabase {
  AppDatabase({DatabaseFactory? factory, this.databasePath})
    : _factory = factory ?? databaseFactory,
      assert(databasePath == null || databasePath != '');

  static const databaseName = 'gijigae.db';

  final DatabaseFactory _factory;
  final String? databasePath;
  Database? _database;

  Future<Database> get instance async {
    final current = _database;
    if (current != null && current.isOpen) {
      return current;
    }

    final resolvedPath =
        databasePath ?? path.join(await getDatabasesPath(), databaseName);
    final opened = await _factory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: DatabaseSchema.currentVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.transaction((transaction) async {
            await DatabaseSchema.createVersion1(transaction);
            await DatabaseSchema.migrate(transaction, 1, version);
          });
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await db.transaction(
            (transaction) =>
                DatabaseSchema.migrate(transaction, oldVersion, newVersion),
          );
        },
      ),
    );
    _database = opened;
    return opened;
  }

  Future<void> close() async {
    final current = _database;
    _database = null;
    if (current != null && current.isOpen) {
      await current.close();
    }
  }
}
