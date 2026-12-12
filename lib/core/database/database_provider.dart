import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite_async/sqlite_async.dart';

import 'package:redneck_pos/core/database/app_database.dart';

/// Opens the persistent local SQLite database inside the app support directory.
Future<SqliteDatabase> openLocalSqliteDatabase() async {
  final dir = await getApplicationSupportDirectory();
  final dbPath = p.join(dir.path, 'redneck_pos.sqlite');
  return SqliteDatabase(path: dbPath);
}

/// Shared [AppDatabase] singleton managed by Riverpod.
///
/// Overridden in unit/widget tests with an in-memory [AppDatabase.forTesting]
/// or fake repository overrides.
final appDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final sqlite = await openLocalSqliteDatabase();
  final db = AppDatabase(sqlite);

  ref.onDispose(() {
    unawaited(db.close().then((_) => sqlite.close()));
  });

  return db;
});
