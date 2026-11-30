import 'dart:convert';
import 'dart:io';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../database/database.dart';
import '../../models/drive_backup_file.dart';
import '../auth/auth_service.dart';
import '../logging/app_logger.dart';
import 'local_backup_service.dart';

/// Service responsible for managing cloud backups in Google Drive's hidden `appDataFolder`.
class GoogleDriveBackupService {
  final AuthService authService;
  final Future<drive.DriveApi> Function()? driveApiOverride;

  GoogleDriveBackupService({
    required this.authService,
    this.driveApiOverride,
  });

  /// Obtains an authenticated [drive.DriveApi] instance.
  Future<drive.DriveApi> _getDriveApi({bool allowInteractive = false}) async {
    if (driveApiOverride != null) {
      return driveApiOverride!();
    }
    final client = await authService.getDriveAuthClient(
      allowInteractive: allowInteractive,
    );
    if (client == null) {
      throw StateError('User is not authorized with Google Drive permissions.');
    }
    return drive.DriveApi(client);
  }

  /// Uploads a new SQLite snapshot of [db] into Google Drive's hidden `appDataFolder`.
  Future<DriveBackupFile> uploadBackup({
    required AppDatabase db,
    bool allowInteractive = false,
  }) async {
    // 0. Export settings, layouts, and category order into the database
    await LocalBackupService.exportSettingsToDatabase(db);

    // 1. Flush SQLite WAL journal
    try {
      await db.customSelect('PRAGMA wal_checkpoint(FULL);').get();
    } catch (e) {
      AppLogger.warn('GoogleDriveBackup', 'WAL checkpoint notice during cloud backup', e);
    }

    final dbFile = await LocalBackupService.getDatabaseFile();
    if (!await dbFile.exists()) {
      throw StateError('Active SQLite database file not found at "${dbFile.path}".');
    }

    // 2. Create a temporary snapshot file for upload
    final now = DateTime.now().toUtc();
    final timestampStr = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final backupFileName = 'vidha_backup_$timestampStr.sqlite';

    final tempDir = await _getTempDirectory();
    final tempSnapshotFile = File(p.join(tempDir.path, backupFileName));

    sqlite.Database? srcDb;
    sqlite.Database? dstDb;
    try {
      srcDb = sqlite.sqlite3.open(dbFile.path, mode: sqlite.OpenMode.readOnly);
      dstDb = sqlite.sqlite3.open(tempSnapshotFile.path);
      await srcDb.backup(dstDb, nPage: -1).drain();
    } catch (_) {
      await dbFile.copy(tempSnapshotFile.path);
    } finally {
      dstDb?.close();
      srcDb?.close();
    }

    // 3. Inspect the snapshot to capture accurate entity metrics
    final metadata = LocalBackupService.inspectBackupFile(tempSnapshotFile.path);
    if (!metadata.isValid) {
      try {
        if (await tempSnapshotFile.exists()) await tempSnapshotFile.delete();
      } catch (_) {}
      throw StateError('Created snapshot is corrupt or invalid: ${metadata.errorMessage}');
    }

    // 4. Construct Drive File metadata
    final driveApi = await _getDriveApi(allowInteractive: allowInteractive);
    final driveFile = drive.File();
    driveFile.name = backupFileName;
    driveFile.parents = ['appDataFolder'];
    driveFile.mimeType = 'application/x-sqlite3';

    final metaPayload = {
      'app': 'vidha',
      'version': 1,
      'categories': metadata.templateCount,
      'logs': metadata.logCount,
      'tags': metadata.tagCount,
      'repetitive': metadata.repetitiveLogCount,
      'timestamp': now.toIso8601String(),
    };

    driveFile.description = jsonEncode(metaPayload);
    driveFile.appProperties = {
      'app': 'vidha',
      'type': 'backup',
      'categories': '${metadata.templateCount}',
      'logs': '${metadata.logCount}',
      'timestamp': now.toIso8601String(),
    };

    final fileSize = await tempSnapshotFile.length();
    final media = drive.Media(tempSnapshotFile.openRead(), fileSize);

    try {
      final uploadedFile = await driveApi.files.create(
        driveFile,
        uploadMedia: media,
        $fields: 'id, name, size, createdTime, modifiedTime, description, appProperties',
      );

      final fileId = uploadedFile.id ?? '';
      return DriveBackupFile(
        id: fileId,
        name: uploadedFile.name ?? backupFileName,
        sizeBytes: int.tryParse(uploadedFile.size ?? '') ?? fileSize,
        createdAt: uploadedFile.createdTime ?? now,
        categoryCount: metadata.templateCount,
        logCount: metadata.logCount,
        description: uploadedFile.description,
      );
    } finally {
      // 5. Clean up temporary snapshot file
      try {
        if (await tempSnapshotFile.exists()) {
          await tempSnapshotFile.delete();
        }
      } catch (e) {
        AppLogger.warn('GoogleDriveBackup', 'Notice deleting temp cloud snapshot', e);
      }
    }
  }

  /// Lists all Vidha backup snapshots stored in Google Drive's hidden `appDataFolder`.
  Future<List<DriveBackupFile>> listBackups({bool allowInteractive = false}) async {
    final driveApi = await _getDriveApi(allowInteractive: allowInteractive);

    final fileList = await driveApi.files.list(
      spaces: 'appDataFolder',
      q: "mimeType = 'application/x-sqlite3' or name contains 'vidha_backup'",
      orderBy: 'createdTime desc',
      $fields: 'files(id, name, size, createdTime, modifiedTime, description, appProperties)',
    );

    final files = fileList.files ?? [];
    final results = <DriveBackupFile>[];

    for (final file in files) {
      if (file.id == null) continue;

      int? categories;
      int? logs;

      // Extract entity metrics from appProperties or description
      if (file.appProperties != null) {
        categories = int.tryParse(file.appProperties!['categories'] ?? '');
        logs = int.tryParse(file.appProperties!['logs'] ?? '');
      }

      if ((categories == null || logs == null) && file.description != null) {
        try {
          final decoded = jsonDecode(file.description!) as Map<String, dynamic>;
          categories ??= decoded['categories'] as int?;
          logs ??= decoded['logs'] as int?;
        } catch (_) {}
      }

      final sizeBytes = int.tryParse(file.size ?? '') ?? 0;
      final createdAt = file.createdTime ?? file.modifiedTime ?? DateTime.now();

      results.add(
        DriveBackupFile(
          id: file.id!,
          name: file.name ?? 'vidha_backup.sqlite',
          sizeBytes: sizeBytes,
          createdAt: createdAt,
          categoryCount: categories,
          logCount: logs,
          description: file.description,
        ),
      );
    }

    return results;
  }

  /// Downloads a cloud backup by [fileId] and restores it into the active database.
  Future<RestoreResult> restoreBackup({
    required String fileId,
    required AppDatabase db,
    bool allowInteractive = false,
  }) async {
    final driveApi = await _getDriveApi(allowInteractive: allowInteractive);

    // 1. Download file stream
    final media = await driveApi.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    );

    if (media is! drive.Media) {
      return const RestoreResult(
        isSuccess: false,
        errorMessage: 'Failed to download backup stream from Google Drive.',
      );
    }

    final tempDir = await _getTempDirectory();
    final tempFilePath = p.join(tempDir.path, 'temp_cloud_restore_$fileId.sqlite');
    final tempFile = File(tempFilePath);

    try {
      final sink = tempFile.openWrite();
      await media.stream.pipe(sink);

      // 2. Validate and restore using LocalBackupService
      final result = await LocalBackupService.restoreBackup(
        db: db,
        sourceBackupPath: tempFilePath,
      );

      return result;
    } catch (e) {
      return RestoreResult(
        isSuccess: false,
        errorMessage: 'Failed to restore cloud backup: $e',
      );
    } finally {
      // 3. Clean up temp download file
      try {
        if (await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
    }
  }

  /// Deletes a cloud backup snapshot from Google Drive.
  Future<void> deleteBackup({
    required String fileId,
    bool allowInteractive = false,
  }) async {
    final driveApi = await _getDriveApi(allowInteractive: allowInteractive);
    await driveApi.files.delete(fileId);
  }

  /// Prunes older cloud backups so that at most [maxBackupsToKeep] remain in Drive.
  ///
  /// Returns the number of excess backup files deleted.
  Future<int> pruneBackups({
    required int maxBackupsToKeep,
    bool allowInteractive = false,
  }) async {
    if (maxBackupsToKeep <= 0) return 0;
    final backups = await listBackups(allowInteractive: allowInteractive);
    // listBackups is sorted createdTime desc (newest first)
    if (backups.length <= maxBackupsToKeep) return 0;

    final toDelete = backups.sublist(maxBackupsToKeep);
    int deletedCount = 0;
    for (final file in toDelete) {
      try {
        await deleteBackup(fileId: file.id, allowInteractive: allowInteractive);
        deletedCount++;
      } catch (e, st) {
        AppLogger.error('GoogleDriveBackup', 'Failed to prune old cloud backup ${file.id}', e, st);
      }
    }
    return deletedCount;
  }

  Future<Directory> _getTempDirectory() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(docs.path, 'temp_cloud'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      final dir = Directory(p.join(Directory.systemTemp.path, 'temp_cloud'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
  }
}
