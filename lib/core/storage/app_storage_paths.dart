import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

/// Local on-disk layout for FlowKarobar under the user's Documents folder.
///
/// ```
/// Documents/flowKarobar/
///   dbs/
///   documents/<businessId>/
///   invoice_branding/
///   exports/
/// ```
///
/// Migration from the legacy Documents-root layout copies FlowKarobar files
/// only. Flowpaisa databases (`flowpaisa_*`, `cashbook_*`) and the old shared
/// `Documents/documents/` tree are left in place.
class AppStoragePaths {
  AppStoragePaths._();

  static const String rootFolderName = 'flowKarobar';
  static const String dbsFolderName = 'dbs';
  static const String documentsFolderName = 'documents';
  static const String invoiceBrandingFolderName = 'invoice_branding';
  static const String exportsFolderName = 'exports';
  static const String _logoPreferenceKey = 'business_logo_path';

  static Future<void>? _migrationFuture;

  static Future<Directory> documentsDirectory() =>
      getApplicationDocumentsDirectory();

  static Future<Directory> appRootDirectory() async {
    final docs = await documentsDirectory();
    return Directory(p.join(docs.path, rootFolderName));
  }

  static Future<Directory> databaseDirectory() async {
    await migrateLegacyDocumentsLayout();
    return _ensureDir(
      Directory(p.join((await appRootDirectory()).path, dbsFolderName)),
    );
  }

  static Future<File> databaseFile(String logicalName) async {
    final name = logicalName.replaceAll(RegExp(r'\.(db|sqlite)$'), '');
    final dir = await databaseDirectory();
    return File(p.join(dir.path, '$name.sqlite'));
  }

  static Future<Directory> attachmentsDirectory(String businessId) async {
    await migrateLegacyDocumentsLayout();
    return _ensureDir(
      Directory(
        p.join(
          (await appRootDirectory()).path,
          documentsFolderName,
          businessId,
        ),
      ),
    );
  }

  static Future<Directory> invoiceBrandingDirectory() async {
    await migrateLegacyDocumentsLayout();
    return _ensureDir(
      Directory(
        p.join((await appRootDirectory()).path, invoiceBrandingFolderName),
      ),
    );
  }

  static Future<Directory> exportsDirectory() async {
    await migrateLegacyDocumentsLayout();
    return _ensureDir(
      Directory(p.join((await appRootDirectory()).path, exportsFolderName)),
    );
  }

  /// If [storedPath] is missing, look for the same file under the new
  /// invoice branding folder.
  static Future<String?> resolveLogoPath(String? storedPath) async {
    if (storedPath == null) return null;
    final trimmed = storedPath.trim();
    if (trimmed.isEmpty) return storedPath;
    if (kIsWeb) return storedPath;

    try {
      if (await File(trimmed).exists()) return trimmed;
      final fallback = File(
        p.join((await invoiceBrandingDirectory()).path, p.basename(trimmed)),
      );
      if (await fallback.exists()) return fallback.path;
    } catch (_) {}
    return storedPath;
  }

  /// One-time (idempotent) move of FlowKarobar files into [rootFolderName].
  static Future<void> migrateLegacyDocumentsLayout() {
    if (kIsWeb) return Future.value();
    return _migrationFuture ??= _migrateLegacyDocumentsLayout();
  }

  static Future<void> _migrateLegacyDocumentsLayout() async {
    try {
      final docs = await documentsDirectory();
      final root = await _ensureDir(
        Directory(p.join(docs.path, rootFolderName)),
      );
      final dbsDir = await _ensureDir(Directory(p.join(root.path, dbsFolderName)));
      final attachmentsRoot = await _ensureDir(
        Directory(p.join(root.path, documentsFolderName)),
      );
      final brandingDir = await _ensureDir(
        Directory(p.join(root.path, invoiceBrandingFolderName)),
      );
      await _ensureDir(Directory(p.join(root.path, exportsFolderName)));

      await _migrateDatabases(docs, dbsDir);
      await _migrateAttachments(docs, attachmentsRoot);
      await _migrateInvoiceBranding(docs, brandingDir);
      await _migrateFlowKarobarExports(docs, Directory(p.join(root.path, exportsFolderName)));
      await _rewriteLogoPaths(dbsDir, brandingDir);

      debugPrint(
        '[AppStorage] Documents layout ready at ${root.path}',
      );
    } catch (e, st) {
      _migrationFuture = null;
      debugPrint('[AppStorage] Migration failed: $e\n$st');
      rethrow;
    }
  }

  static Future<void> _migrateDatabases(Directory docs, Directory dbsDir) async {
    final entities = docs.listSync(followLinks: false);
    final sqliteFiles = <File>[];
    for (final entity in entities) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (_isFlowKarobarSqliteName(name) && name.toLowerCase().endsWith('.sqlite')) {
        sqliteFiles.add(entity);
      }
    }

    for (final source in sqliteFiles) {
      final fileName = p.basename(source.path);
      final dest = File(p.join(dbsDir.path, fileName));
      final destWal = File('${dest.path}-wal');
      final destShm = File('${dest.path}-shm');
      final sourceWal = File('${source.path}-wal');
      final sourceShm = File('${source.path}-shm');

      if (await dest.exists()) {
        // Destination already has this database. Never overwrite it with a
        // leftover legacy copy.
        await _tryDeleteFlowKarobarLegacyDb(source, sourceWal, sourceShm);
        continue;
      }

      await _checkpointSqlite(source);
      await _copyFileVerified(source, dest);
      if (await sourceWal.exists()) {
        await _copyFileVerified(sourceWal, destWal);
      }
      if (await sourceShm.exists()) {
        await _copyFileVerified(sourceShm, destShm);
      }

      if (!await dest.exists()) {
        throw StateError('Failed to copy database ${source.path}');
      }
      await _tryDeleteFlowKarobarLegacyDb(source, sourceWal, sourceShm);
    }
  }

  static Future<void> _migrateAttachments(
    Directory docs,
    Directory attachmentsRoot,
  ) async {
    final legacyRoot = Directory(p.join(docs.path, documentsFolderName));
    if (!await legacyRoot.exists()) return;

    final flowpaisaIds = await _flowpaisaCashbookIds(docs);
    final flowKarobarIds = await _flowKarobarBusinessIds();

    await for (final entity in legacyRoot.list(followLinks: false)) {
      if (entity is! Directory) continue;
      final folderId = p.basename(entity.path);
      if (folderId.isEmpty || folderId == '.' || folderId == '..') continue;

      final isFlowpaisaOnly = flowpaisaIds.contains(folderId) &&
          folderId != 'default' &&
          !flowKarobarIds.contains(folderId);
      if (isFlowpaisaOnly) {
        // Leave Flowpaisa attachment folders untouched.
        continue;
      }

      final destDir = await _ensureDir(
        Directory(p.join(attachmentsRoot.path, folderId)),
      );
      await _copyDirectoryMissingOnly(entity, destDir);
    }
  }

  static Future<void> _migrateInvoiceBranding(
    Directory docs,
    Directory brandingDir,
  ) async {
    final legacy = Directory(p.join(docs.path, invoiceBrandingFolderName));
    if (!await legacy.exists()) return;
    // Copy, do not delete: Flowpaisa may still read Documents/invoice_branding.
    await _copyDirectoryMissingOnly(legacy, brandingDir);
  }

  static Future<void> _migrateFlowKarobarExports(
    Directory docs,
    Directory exportsDir,
  ) async {
    await for (final entity in docs.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (!name.toLowerCase().startsWith('flowkarobar_export_')) continue;
      final dest = File(p.join(exportsDir.path, name));
      if (await dest.exists()) continue;
      await _copyFileVerified(entity, dest);
      await _tryDelete(entity);
    }
  }

  static Future<void> _rewriteLogoPaths(
    Directory dbsDir,
    Directory brandingDir,
  ) async {
    if (!await dbsDir.exists()) return;
    await for (final entity in dbsDir.list(followLinks: false)) {
      if (entity is! File) continue;
      if (!entity.path.toLowerCase().endsWith('.sqlite')) continue;
      _rewriteLogoPathInDatabase(entity, brandingDir);
    }
  }

  static void _rewriteLogoPathInDatabase(File dbFile, Directory brandingDir) {
    final db = sqlite3.open(dbFile.path);
    try {
      final rows = db.select(
        'SELECT value FROM user_preferences WHERE key = ? AND is_deleted = 0',
        [_logoPreferenceKey],
      );
      if (rows.isEmpty) return;
      final stored = rows.first['value'] as String?;
      if (stored == null || stored.trim().isEmpty) return;

      final current = stored.trim();
      if (File(current).existsSync() &&
          p.isWithin(brandingDir.path, current)) {
        return;
      }

      final candidate = File(p.join(brandingDir.path, p.basename(current)));
      if (!candidate.existsSync()) return;
      if (p.equals(current, candidate.path)) return;

      db.execute(
        'UPDATE user_preferences SET value = ? WHERE key = ?',
        [candidate.path, _logoPreferenceKey],
      );
      debugPrint(
        '[AppStorage] Rewrote logo path in ${p.basename(dbFile.path)}',
      );
    } catch (e) {
      debugPrint(
        '[AppStorage] Logo path rewrite skipped for ${dbFile.path}: $e',
      );
    } finally {
      db.dispose();
    }
  }

  static bool _isFlowKarobarSqliteName(String name) {
    final lower = name.toLowerCase();
    if (lower.startsWith('flowpaisa') || lower.startsWith('cashbook')) {
      return false;
    }
    if (lower == 'flowkarobar.sqlite' ||
        lower.startsWith('flowkarobar.sqlite-')) {
      return true;
    }
    if (lower.startsWith('flowkarobar_') && lower.contains('.sqlite')) {
      return true;
    }
    if (lower.startsWith('business_') && lower.contains('.sqlite')) {
      return true;
    }
    return false;
  }

  static Future<Set<String>> _flowpaisaCashbookIds(Directory docs) async {
    final ids = <String>{};
    await for (final entity in docs.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path).toLowerCase();
      final match = RegExp(r'^cashbook_([^./]+)').firstMatch(name);
      if (match == null) continue;
      var id = match.group(1)!;
      id = id.replaceAll(RegExp(r'\.sqlite.*$'), '');
      // cashbook_<uuid> or cashbook_<uuid>_<timestamp>
      final uuidMatch = RegExp(
        r'^([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})',
      ).firstMatch(id);
      ids.add(uuidMatch?.group(1) ?? id);
    }
    return ids;
  }

  static Future<Set<String>> _flowKarobarBusinessIds() async {
    final ids = <String>{'default'};
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('businesses_list') ?? const [];
      for (final raw in list) {
        final match = RegExp(r'"id"\s*:\s*"([^"]+)"').firstMatch(raw);
        if (match != null) ids.add(match.group(1)!);
      }
    } catch (_) {}
    return ids;
  }

  static Future<void> _copyDirectoryMissingOnly(
    Directory source,
    Directory dest,
  ) async {
    await _ensureDir(dest);
    await for (final entity in source.list(recursive: true, followLinks: false)) {
      final relative = p.relative(entity.path, from: source.path);
      final targetPath = p.join(dest.path, relative);
      if (entity is Directory) {
        await _ensureDir(Directory(targetPath));
      } else if (entity is File) {
        final target = File(targetPath);
        if (await target.exists()) continue;
        await _ensureDir(target.parent);
        await _copyFileVerified(entity, target);
      }
    }
  }

  static Future<void> _copyFileVerified(File source, File dest) async {
    if (await dest.exists()) return;
    await _ensureDir(dest.parent);
    await source.copy(dest.path);
    final sourceLength = await source.length();
    final destLength = await dest.length();
    if (sourceLength != destLength) {
      await _tryDelete(dest);
      throw StateError(
        'Copy verification failed for ${source.path} -> ${dest.path}',
      );
    }
  }

  static Future<void> _checkpointSqlite(File dbFile) async {
    if (!await dbFile.exists()) return;
    try {
      final db = sqlite3.open(dbFile.path);
      try {
        db.execute('PRAGMA wal_checkpoint(FULL);');
      } finally {
        db.dispose();
      }
    } catch (e) {
      debugPrint('[AppStorage] Checkpoint skipped for ${dbFile.path}: $e');
    }
  }

  static Future<void> _tryDeleteFlowKarobarLegacyDb(
    File sqlite,
    File wal,
    File shm,
  ) async {
    final name = p.basename(sqlite.path);
    if (!_isFlowKarobarSqliteName(name)) return;
    await _tryDelete(sqlite);
    await _tryDelete(wal);
    await _tryDelete(shm);
  }

  static Future<void> _tryDelete(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('[AppStorage] Could not remove ${file.path}: $e');
    }
  }

  static Future<Directory> _ensureDir(Directory dir) async {
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
