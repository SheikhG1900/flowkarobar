import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flowkarobar/private/keys.dart';

import 'windows_auth_stub.dart' if (dart.library.io) 'windows_auth_io.dart';

class GoogleDriveService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: Platform.isWindows
        ? PrivateKeys.googleClientId
        : null,
    scopes: [
      drive.DriveApi.driveAppdataScope,
      drive.DriveApi.driveFileScope,
    ],
  );

  GoogleSignInAccount? _currentUser;
  drive.DriveApi? _driveApi;

  // Getters
  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isDriveApiInitialized => _driveApi != null;
  drive.DriveApi? get driveApi => _driveApi;

  /// Initialize and try to sign in silently
  Future<GoogleSignInAccount?> init() async {
    if (!kIsWeb && Platform.isWindows) {
      final account = await WindowsAuthHelper.silentSignInWindows(
        PrivateKeys.googleClientId,
        PrivateKeys.googleClientSecret,
        [
          drive.DriveApi.driveAppdataScope,
          drive.DriveApi.driveFileScope,
          'https://www.googleapis.com/auth/userinfo.profile',
          'https://www.googleapis.com/auth/userinfo.email',
        ],
      );
      if (account != null) {
        _currentUser = account;
        _driveApi = WindowsAuthHelper.getDriveApiWindows();
      }
      return account;
    }

    _googleSignIn.onCurrentUserChanged.listen((account) {
      _currentUser = account;
    });

    try {
      final account = await _googleSignIn.signInSilently();
      if (account != null) {
        _currentUser = account;
        await _initializeDriveApi();
      }
      return account;
    } catch (e) {
      if (kDebugMode) {
        print('Silent sign-in failed: $e');
      }
      return null;
    }
  }

  /// Sign in explicitly
  Future<GoogleSignInAccount?> signIn() async {
    if (!kIsWeb && Platform.isWindows) {
      final account = await WindowsAuthHelper.signInWindows(
        PrivateKeys.googleClientId,
        PrivateKeys.googleClientSecret,
        [
          drive.DriveApi.driveAppdataScope,
          drive.DriveApi.driveFileScope,
          'https://www.googleapis.com/auth/userinfo.profile',
          'https://www.googleapis.com/auth/userinfo.email',
        ],
      );
      if (account != null) {
        _currentUser = account;
        _driveApi = WindowsAuthHelper.getDriveApiWindows();
      }
      return account;
    }

    try {
      final account = await _googleSignIn.signIn();
      if (account != null) {
        _currentUser = account;
        await _initializeDriveApi();
      }
      return account;
    } catch (e) {
      if (kDebugMode) {
        print('Sign in failed: $e');
      }
      // rethrow; // Don't rethrow, just return null so the UI can handle it gracefully
      return null;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    if (!kIsWeb && Platform.isWindows) {
      await WindowsAuthHelper.signOutWindows();
      _currentUser = null;
      _driveApi = null;
      return;
    }

    await _googleSignIn.signOut();
    _currentUser = null;
    _driveApi = null;
  }

  /// Initialize Drive API client
  Future<void> _initializeDriveApi({bool forceRefresh = false}) async {
    if (!kIsWeb && Platform.isWindows) {
      if (forceRefresh) {
        // Try silent sign-in first with forceRefresh: true to refresh the token silently
        final account = await WindowsAuthHelper.silentSignInWindows(
          PrivateKeys.googleClientId,
          PrivateKeys.googleClientSecret,
          [
            drive.DriveApi.driveAppdataScope,
            drive.DriveApi.driveFileScope,
            'https://www.googleapis.com/auth/userinfo.profile',
            'https://www.googleapis.com/auth/userinfo.email',
          ],
          forceRefresh: true,
        );
        if (account != null) {
          _currentUser = account;
          _driveApi = WindowsAuthHelper.getDriveApiWindows();
          return;
        }

        // If silent refresh fails, do NOT automatically sign out or sign in explicitly.
        // Just print a warning and return.
        if (kDebugMode) {
          print('GoogleDriveService: Silent token refresh failed on Windows. Not forcing explicit sign-in.');
        }
      }
      return;
    }

    if (_currentUser == null) {
      if (kDebugMode) {
        print(
            'GoogleDriveService: Cannot initialize Drive API: No user signed in');
      }
      return;
    }

    if (kDebugMode) {
      print(
          'GoogleDriveService: Initializing Drive API for user: ${_currentUser!.email} (forceRefresh: $forceRefresh)');
    }
    try {
      if (forceRefresh) {
        // Try to sign in silently first to refresh the token silently without disconnecting or popping up a dialog
        final account = await _googleSignIn.signInSilently();
        if (account != null) {
          _currentUser = account;
        } else {
          if (kDebugMode) {
            print('GoogleDriveService: Silent token refresh failed on Android/iOS. Not forcing explicit sign-in.');
          }
          return;
        }
      }

      // Use the extension method
      if (kDebugMode) {
        print('GoogleDriveService: Getting authenticated client...');
      }
      final client = await _googleSignIn.authenticatedClient();

      if (client != null) {
        _driveApi = drive.DriveApi(client);
        if (kDebugMode) {
          print('GoogleDriveService: Drive API successfully initialized');
        }
      } else {
        if (kDebugMode) {
          print('GoogleDriveService: Failed to get authenticated client');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('GoogleDriveService: Error initializing Drive API: $e');
      }
    }
  }

  /// Force re-authentication to fix invalid tokens
  Future<void> reauthenticate() async {
    await _initializeDriveApi(forceRefresh: true);
  }

  /// Execute a Drive API operation with automatic token refresh and retry
  Future<T> _executeWithRetry<T>(Future<T> Function() operation) async {
    if (_driveApi == null) {
      if (_currentUser != null) {
        await _initializeDriveApi();
      }
      if (_driveApi == null) {
        throw Exception('Drive API not initialized');
      }
    }

    try {
      return await operation();
    } catch (e) {
      final errorStr = e.toString();
      if (errorStr.contains('Access was denied') ||
          errorStr.contains('invalid_token') ||
          errorStr.contains('401')) {
        if (kDebugMode) {
          print('GoogleDriveService: Access denied or invalid token. Attempting re-authentication...');
        }
        await reauthenticate();
        if (_driveApi == null) {
          throw Exception('Drive API not initialized after re-authentication');
        }
        if (kDebugMode) {
          print('GoogleDriveService: Re-authenticated successfully. Retrying operation...');
        }
        return await operation();
      }
      rethrow;
    }
  }

  static const String _rootBackupFolderName = 'FlowKarobar Backups';
  static const String _legacyRootBackupFolderName = 'Flowpaisa Backups';

  /// Resolve the Drive app-data root, renaming a legacy Flowpaisa folder if needed.
  Future<String> _getRootBackupFolderId() async {
    final currentQuery =
        "mimeType = 'application/vnd.google-apps.folder' and name = '$_rootBackupFolderName' and 'appDataFolder' in parents and trashed = false";
    final current = await _driveApi!.files.list(
      q: currentQuery,
      spaces: 'appDataFolder',
    );
    if (current.files?.isNotEmpty == true) {
      return current.files!.first.id!;
    }

    final legacyQuery =
        "mimeType = 'application/vnd.google-apps.folder' and name = '$_legacyRootBackupFolderName' and 'appDataFolder' in parents and trashed = false";
    final legacy = await _driveApi!.files.list(
      q: legacyQuery,
      spaces: 'appDataFolder',
    );
    if (legacy.files?.isNotEmpty == true) {
      final legacyId = legacy.files!.first.id!;
      await _driveApi!.files.update(
        drive.File()..name = _rootBackupFolderName,
        legacyId,
      );
      return legacyId;
    }

    return _getOrCreateFolder(_rootBackupFolderName);
  }

  /// Get or Create a folder in appDataFolder
  Future<String> _getOrCreateFolder(String folderName,
      {String? parentId}) async {
    return _executeWithRetry(() async {
      final parentQuery = parentId != null
          ? "'$parentId' in parents"
          : "'appDataFolder' in parents";
      final query =
          "mimeType = 'application/vnd.google-apps.folder' and name = '$folderName' and $parentQuery and trashed = false";

      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
      );

      if (list.files?.isNotEmpty == true) {
        return list.files!.first.id!;
      } else {
        // Create folder
        final folder = drive.File()
          ..name = folderName
          ..mimeType = 'application/vnd.google-apps.folder'
          ..parents = [parentId ?? 'appDataFolder'];

        final result = await _driveApi!.files.create(
          folder,
          uploadMedia: null,
        );
        return result.id!;
      }
    });
  }

  /// Get or Create cashbook folder in appDataFolder for Sync
  Future<String> getOrCreateCashbookFolder(String cashbookId,
      {String? cashbookName, String? color, String? icon}) async {
    return _executeWithRetry(() async {
      final rootFolderId = await _getRootBackupFolderId();

      // We search for the sync folder specifically
      final syncFolderId =
          await _getOrCreateFolder('Sync Data', parentId: rootFolderId);

      if (cashbookId.isEmpty) return syncFolderId;

      // Format: id|name|color|icon
      String folderName = cashbookId;
      if (cashbookName != null) {
        folderName += '|$cashbookName';
        if (color != null && icon != null) {
          folderName += '|$color|$icon';
        }
      }

      // Check if folder with this ID exists in Sync Data
      final query =
          "mimeType = 'application/vnd.google-apps.folder' and '$syncFolderId' in parents and name contains '$cashbookId' and trashed = false";
      final list = await _driveApi!.files.list(q: query, spaces: 'appDataFolder');

      if (list.files?.isNotEmpty == true) {
        final existingFolder = list.files!.first;
        // Update folder name if metadata changed
        if (cashbookName != null && existingFolder.name != folderName) {
          await _driveApi!.files.update(
            drive.File()..name = folderName,
            existingFolder.id!,
          );
        }
        return existingFolder.id!;
      }

      return _getOrCreateFolder(folderName, parentId: syncFolderId);
    });
  }

  /// Get or Create a separate backup folder for full DB snapshots
  Future<String> getOrCreateBackupFolder(String cashbookId,
      {String? cashbookName, String? color, String? icon}) async {
    return _executeWithRetry(() async {
      final rootFolderId = await _getRootBackupFolderId();

      // We search for the backups folder specifically
      final backupRootId =
          await _getOrCreateFolder('Backups', parentId: rootFolderId);

      if (cashbookId.isEmpty) return backupRootId;

      // Format: id|name|color|icon
      String folderName = cashbookId;
      if (cashbookName != null) {
        folderName += '|$cashbookName';
        if (color != null && icon != null) {
          folderName += '|$color|$icon';
        }
      }

      // Check if folder with this ID exists in Backups
      final query =
          "mimeType = 'application/vnd.google-apps.folder' and '$backupRootId' in parents and name contains '$cashbookId' and trashed = false";
      final list = await _driveApi!.files.list(q: query, spaces: 'appDataFolder');

      if (list.files?.isNotEmpty == true) {
        final existingFolder = list.files!.first;
        // Update folder name if metadata changed
        if (cashbookName != null && existingFolder.name != folderName) {
          await _driveApi!.files.update(
            drive.File()..name = folderName,
            existingFolder.id!,
          );
        }
        return existingFolder.id!;
      }

      return _getOrCreateFolder(folderName, parentId: backupRootId);
    });
  }

  /// Upload database file
  Future<String?> uploadDatabase(File file,
      {String? cashbookId,
      String? cashbookName,
      String? color,
      String? icon}) async {
    return _executeWithRetry(() async {
      // 1. Check if backup folder exists (in the new 'Backups' subfolder)
      final folderId = await getOrCreateBackupFolder(
        cashbookId ?? '',
        cashbookName: cashbookName,
        color: color,
        icon: icon,
      );
      if (kDebugMode) {
        print('Backup folder ID: $folderId');
      }

      // If file path is empty, we only wanted to update/create the folder metadata
      if (file.path.isEmpty) {
        return folderId;
      }

      // 2. Create file metadata
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final fileName = 'flowkarobar_backup_$timestamp.db';

      final driveFile = drive.File()
        ..name = fileName
        ..parents = [folderId];

      // 3. Upload
      final fileSize = await file.length();
      if (kDebugMode) {
        print('Uploading file: $fileName, size: $fileSize bytes');
      }

      try {
        final media = drive.Media(file.openRead(), fileSize);
        final result = await _driveApi!.files.create(
          driveFile,
          uploadMedia: media,
        );

        if (kDebugMode) {
          print('Upload complete. File ID: ${result.id}');
        }
        return result.id;
      } catch (e) {
        if (e.toString().contains('storage quota has been exceeded') || e.toString().contains('quotaExceeded')) {
          throw Exception('Google Drive storage is full. Please free up some space and try again.');
        }
        rethrow;
      }
    });
  }

  /// List available backups
  Future<List<drive.File>> listBackups({String? cashbookId}) async {
    return _executeWithRetry(() async {
      try {
        final folderId = await getOrCreateBackupFolder(cashbookId ?? '');
        // Filter out manifest.json and delta files (v*.json) from the backup list
        final query =
            "'$folderId' in parents and trashed = false and name contains '.db'";

        final fileList = await _driveApi!.files.list(
          q: query,
          orderBy: 'createdTime desc',
          spaces: 'appDataFolder',
          $fields: 'files(id, name, createdTime, size)',
        );

        return fileList.files ?? [];
      } catch (e) {
        if (kDebugMode) {
          print('List backups failed: $e');
        }
        return [];
      }
    });
  }

  /// Download a backup file
  Future<void> downloadBackup(
    String fileId,
    File targetFile, {
    int? fileSize,
    void Function(double progress)? onProgress,
  }) async {
    return _executeWithRetry(() async {
      final media = await _driveApi!.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final totalBytes = media.length ?? fileSize ?? 0;
      final stream = onProgress != null
          ? ProgressStream(media.stream, totalBytes, onProgress)
          : media.stream;

      final sink = targetFile.openWrite();
      await stream.pipe(sink);
      await sink.close();
    });
  }

  /// Download a file with its ETag
  Future<({String content, String etag})> downloadFileWithETag(
      String fileId) async {
    return _executeWithRetry(() async {
      // 1. Get the file content
      final response = await _driveApi!.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;
      final content = await utf8.decodeStream(response.stream);

      // 2. Get the file metadata (ETag)
      final dynamic metadata = await _driveApi!.files.get(fileId, $fields: '*');

      String etagValue = '';
      try {
        final Map<String, dynamic> jsonMap = metadata.toJson();
        etagValue = jsonMap['etag']?.toString() ?? '';
      } catch (e) {
        try {
          final String encoded = json.encode(metadata);
          final Map<String, dynamic> decoded = json.decode(encoded);
          etagValue = decoded['etag']?.toString() ?? '';
        } catch (e2) {
          if (kDebugMode) {
            print('GoogleDriveService: All ETag extraction methods failed: $e2');
          }
        }
      }

      return (content: content, etag: etagValue);
    });
  }

  /// Upload or update a file
  Future<String> uploadFile({
    required String name,
    required String content,
    required String parentId,
    String? etag,
    String? fileId,
  }) async {
    final driveFile = drive.File()
      ..name = name
      ..parents = fileId == null ? [parentId] : null;

    return _executeWithRetry(() async {
      final media = drive.Media(
        Stream.value(utf8.encode(content)),
        utf8.encode(content).length,
      );

      if (fileId != null) {
        final result = await _driveApi!.files.update(
          driveFile,
          fileId,
          uploadMedia: media,
        );
        return result.id!;
      } else {
        final result = await _driveApi!.files.create(
          driveFile,
          uploadMedia: media,
        );
        return result.id!;
      }
    });
  }

  /// Upload a binary file (like a ZIP backup)
  Future<String> uploadBinaryFile(File file, {
    required String name,
    required String parentId,
    void Function(double progress)? onProgress,
  }) async {
    final driveFile = drive.File()
      ..name = name
      ..parents = [parentId];

    final fileSize = await file.length();

    return _executeWithRetry(() async {
      final stream = file.openRead();
      final progressStream = onProgress != null
          ? ProgressStream(stream, fileSize, onProgress)
          : stream;
      final media = drive.Media(progressStream, fileSize);

      final result = await _driveApi!.files.create(
        driveFile,
        uploadMedia: media,
      );
      return result.id!;
    });
  }

  /// Get file ID by name in a specific folder
  Future<String?> getFileIdByName(String name, String folderId) async {
    return _executeWithRetry(() async {
      final query =
          "name = '$name' and '$folderId' in parents and trashed = false";
      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
        $fields: 'files(id)',
      );

      if (list.files?.isNotEmpty == true) {
        return list.files!.first.id;
      }
      return null;
    });
  }

  /// Delete a file by ID
  Future<void> deleteFile(String fileId) async {
    await _executeWithRetry(() async {
      await _driveApi!.files.delete(fileId);
    });
  }

  /// List sync files (v*.json) in a folder
  Future<List<drive.File>> listSyncFiles(String folderId) async {
    return _executeWithRetry(() async {
      final query =
          "'$folderId' in parents and name contains 'v' and name contains '.json' and trashed = false";
      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
        $fields: 'files(id, name, size, createdTime)',
      );

      return list.files ?? [];
    });
  }

  /// List every Drive page for an app-data query.
  Future<List<drive.File>> _listFilesPaged(String query) async {
    final files = <drive.File>[];
    String? pageToken;
    do {
      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
        pageSize: 100,
        pageToken: pageToken,
        $fields: 'nextPageToken, files(id, name)',
      );
      if (list.files != null) {
        files.addAll(list.files!);
      }
      pageToken = list.nextPageToken;
    } while (pageToken != null && pageToken.isNotEmpty);
    return files;
  }

  /// List all folders in appDataFolder to find other businesses
  Future<List<String>> listCashbookIds() async {
    return _executeWithRetry(() async {
      final rootFolderId = await _getRootBackupFolderId();
      final syncFolderId =
          await _getOrCreateFolder('Sync Data', parentId: rootFolderId);
      final backupFolderId =
          await _getOrCreateFolder('Backups', parentId: rootFolderId);

      final List<String> allNames = [];

      for (final parentId in [syncFolderId, backupFolderId]) {
        final query =
            "mimeType = 'application/vnd.google-apps.folder' and '$parentId' in parents and trashed = false";
        final folders = await _listFilesPaged(query);
        allNames.addAll(
          folders.map((f) => f.name).whereType<String>(),
        );
      }

      return allNames.toSet().toList();
    });
  }

  /// List folders with a custom query
  Future<List<drive.File>> listFoldersWithQuery(String query) async {
    return _executeWithRetry(() async {
      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
        $fields: 'files(id, name)',
      );
      return list.files ?? [];
    });
  }

  /// List files with a custom query
  Future<List<drive.File>> listFilesWithQuery(String query) async {
    return _executeWithRetry(() async {
      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
        $fields: 'files(id, name)',
      );
      return list.files ?? [];
    });
  }

  /// List all files in a folder
  Future<List<drive.File>> listAllFilesInFolder(String folderId) async {
    return _executeWithRetry(() async {
      final query = "'$folderId' in parents and trashed = false";
      final list = await _driveApi!.files.list(
        q: query,
        spaces: 'appDataFolder',
        $fields: 'files(id, name)',
      );
      return list.files ?? [];
    });
  }

  /// Delete all cloud data for a specific cashbook
  Future<void> deleteCashbookFromCloud(String cashbookId) async {
    return _executeWithRetry(() async {
      final rootFolderId = await _getRootBackupFolderId();
      final syncFolderId =
          await _getOrCreateFolder('Sync Data', parentId: rootFolderId);
      final backupFolderId =
          await _getOrCreateFolder('Backups', parentId: rootFolderId);

      for (final parentId in [syncFolderId, backupFolderId]) {
        final query =
            "mimeType = 'application/vnd.google-apps.folder' and '$parentId' in parents and name contains '$cashbookId' and trashed = false";
        final list =
            await _driveApi!.files.list(q: query, spaces: 'appDataFolder');

        if (list.files != null) {
          for (final folder in list.files!) {
            if (folder.id != null) {
              // Delete all files inside first (optional but safer)
              final children = await listAllFilesInFolder(folder.id!);
              for (final child in children) {
                if (child.id != null) {
                  await deleteFile(child.id!);
                }
              }
              // Delete the folder itself
              await deleteFile(folder.id!);
            }
          }
        }
      }
    });
  }
}

class WindowsGoogleSignInAccount implements GoogleSignInAccount {
  @override
  final String email;
  @override
  final String? displayName;
  @override
  final String id;
  @override
  final String? photoUrl;
  @override
  final String? serverAuthCode = null;

  WindowsGoogleSignInAccount({
    required this.email,
    this.displayName,
    required this.id,
    this.photoUrl,
  });

  @override
  Future<GoogleSignInAuthentication> get authentication => Future.value(
    WindowsGoogleSignInAuthentication(),
  );

  @override
  Future<void> clearAuthCache() async {}

  @override
  Future<Map<String, String>> get authHeaders => Future.value({});
}

class WindowsGoogleSignInAuthentication implements GoogleSignInAuthentication {
  @override
  final String? accessToken = null;
  @override
  final String? idToken = null;
  @override
  final String? serverAuthCode = null;
}

class ProgressStream extends Stream<List<int>> {
  final Stream<List<int>> _source;
  final int _totalBytes;
  final void Function(double progress) _onProgress;
  int _bytesSent = 0;

  ProgressStream(this._source, this._totalBytes, this._onProgress);

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return _source.listen(
      (data) {
        _bytesSent += data.length;
        if (_totalBytes > 0) {
          final progress = _bytesSent / _totalBytes;
          _onProgress(progress.clamp(0.0, 1.0));
        }
        if (onData != null) onData(data);
      },
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}
