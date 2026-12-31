import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/core/database/database.dart';
import 'package:flowkarobar/features/businesses/presentation/providers/business_provider.dart';
import 'package:drift/drift.dart';

// Database instance cache to prevent multiple instances during Phoenix restart
AppDatabase? _cachedDatabase;
String? _cachedDbPath;

/// Open SQLite connections keyed by logical db path (no `.db` / `.sqlite`).
/// Inactive businesses stay in this map after a switch so we can close them
/// later, when restore/delete needs the Windows file lock released.
final Map<String, AppDatabase> _openDatabases = {};

String _logicalDbPath(String dbPath) =>
    dbPath.replaceAll(RegExp(r'\.(db|sqlite)$'), '');

AppDatabase _databaseFor(String dbPath) {
  final key = _logicalDbPath(dbPath);
  final existing = _openDatabases[key];
  if (existing != null) return existing;

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(fileName: '${key}.db');
  _openDatabases[key] = db;
  return db;
}

/// Clears the cached database instance.
/// Call this before deleting the database file or performing a hard reset.
void clearDatabaseCache() {
  _cachedDatabase = null;
  _cachedDbPath = null;
}

Future<void> _closeDatabase(AppDatabase db) async {
  const attempts = 8;
  for (var i = 0; i < attempts; i++) {
    try {
      await db.close();
      return;
    } catch (_) {
      if (i == attempts - 1) rethrow;
      await Future<void>.delayed(Duration(milliseconds: 120 * (i + 1)));
    }
  }
}

/// Closes every open connection to [dbPath] so Windows can replace/delete the file.
Future<void> releaseDatabaseFile(String dbPath) async {
  final key = _logicalDbPath(dbPath);
  final db = _openDatabases.remove(key);

  if (_cachedDbPath != null && _logicalDbPath(_cachedDbPath!) == key) {
    clearDatabaseCache();
  }

  if (db != null) {
    await _closeDatabase(db);
  }

  // Drift/sqlite isolates can keep a short Windows file lock after close().
  await Future<void>.delayed(const Duration(milliseconds: 150));
}

// Database provider - reactive to active business
final databaseProvider = Provider<AppDatabase>((ref) {
  // Watch active business to recreate database on switch
  final activeBusiness = ref.watch(activeBusinessProvider);
  final db = _databaseFor(activeBusiness.dbPath);

  _cachedDatabase = db;
  _cachedDbPath = activeBusiness.dbPath;

  // Dispose when provider is destroyed or active business changes
  ref.onDispose(() {
    // We DON'T close the database here because Phoenix.rebirth() will immediately
    // re-request this provider. If we close it, the next request might fail
    // or cause race conditions with the underlying SQLite connection.
    // Restore/delete close connections through [releaseDatabaseFile].
  });

  return db;
});
