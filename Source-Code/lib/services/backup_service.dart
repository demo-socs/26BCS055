import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import '../models/models.dart';
import '../utils/formatters.dart';
import 'database_service.dart';
import 'photo_storage_service.dart';

class BackupException implements Exception {
  BackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BackupService {
  BackupService({
    required this.dbService,
    required this.photoService,
    Directory? overrideBackupsDir,
  }) : _overrideBackupsDir = overrideBackupsDir;

  final DatabaseService dbService;
  final PhotoStorageService photoService;
  final Directory? _overrideBackupsDir;

  Future<Directory> getBackupsDir() async {
    if (_overrideBackupsDir != null) {
      if (!await _overrideBackupsDir.exists()) {
        await _overrideBackupsDir.create(recursive: true);
      }
      return _overrideBackupsDir;
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, AppConstants.backupsDirName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Creates an offline `.zip` archive containing `manifest.json`, `data.json`,
  /// and every photo inside the app's private photo directory.
  Future<BackupInfo> createBackup() async {
    final now = DateTime.now();
    final tables = await dbService.exportAllTables();
    final dataJson = jsonEncode(tables);
    final dataBytes = utf8.encode(dataJson);
    final dataChecksum = sha256.convert(dataBytes).toString();

    final archive = Archive();
    archive.addFile(ArchiveFile('data.json', dataBytes.length, dataBytes));

    final photoFiles = await photoService.listPhotoFiles();
    int photoCount = 0;
    for (final file in photoFiles) {
      final bytes = await file.readAsBytes();
      final name = p.basename(file.path);
      archive.addFile(ArchiveFile('photos/$name', bytes.length, bytes));
      photoCount++;
    }

    final manifest = <String, Object?>{
      'app': AppConstants.appName,
      'format_version': AppConstants.backupFormatVersion,
      'created_at': now.toIso8601String(),
      'data_sha256': dataChecksum,
      'counts': {
        'rooms': tables['rooms']?.length ?? 0,
        'cupboards': tables['cupboards']?.length ?? 0,
        'drawers': tables['drawers']?.length ?? 0,
        'storage_photos': tables['storage_photos']?.length ?? 0,
        'items': tables['items']?.length ?? 0,
        'photo_markers': tables['photo_markers']?.length ?? 0,
        'borrowers': tables['borrowers']?.length ?? 0,
        'loans': tables['loans']?.length ?? 0,
        'move_history': tables['move_history']?.length ?? 0,
        'photo_files': photoCount,
      },
    };
    final manifestBytes = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));

    final encoded = ZipEncoder().encode(archive);
    final backupsDir = await getBackupsDir();
    final fileName = 'keykeeper_backup_${AppFormatters.fileTimestamp(now)}.zip';
    final outFile = File(p.join(backupsDir.path, fileName));
    final tmpFile = File('${outFile.path}.tmp');
    await tmpFile.writeAsBytes(encoded, flush: true);
    await tmpFile.rename(outFile.path);

    final size = await outFile.length();
    return BackupInfo(
      filePath: outFile.path,
      fileName: fileName,
      createdAt: now,
      sizeBytes: size,
      roomCount: tables['rooms']?.length ?? 0,
      itemCount: tables['items']?.length ?? 0,
      photoCount: photoCount,
    );
  }

  /// Inspects a backup `.zip` without changing any app data.
  Future<BackupPreview> inspectBackup(String zipPath) async {
    final file = File(zipPath);
    if (!await file.exists()) {
      throw BackupException('Backup file could not be found.');
    }
    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final manifestFile = archive.findFile('manifest.json');
    final dataFile = archive.findFile('data.json');
    if (manifestFile == null || dataFile == null) {
      throw BackupException('Invalid backup file: missing manifest or data.');
    }

    final manifestBytes = _readArchiveBytes(manifestFile);
    final dataBytes = _readArchiveBytes(dataFile);
    final manifest = jsonDecode(utf8.decode(manifestBytes)) as Map<String, dynamic>;
    final expectedHash = (manifest['data_sha256'] as String?) ?? '';
    final actualHash = sha256.convert(dataBytes).toString();
    final counts = (manifest['counts'] as Map<String, dynamic>?) ?? const {};

    final photoFilesInZip = archive.files
        .where((f) => f.isFile && f.name.startsWith('photos/'))
        .length;

    return BackupPreview(
      filePath: zipPath,
      formatVersion: (manifest['format_version'] as String?) ?? '1.0',
      createdAt: DateTime.tryParse((manifest['created_at'] as String?) ?? '') ??
          await file.lastModified(),
      rooms: (counts['rooms'] as int?) ?? 0,
      cupboards: (counts['cupboards'] as int?) ?? 0,
      drawers: (counts['drawers'] as int?) ?? 0,
      items: (counts['items'] as int?) ?? 0,
      photos: photoFilesInZip,
      borrowers: (counts['borrowers'] as int?) ?? 0,
      loans: (counts['loans'] as int?) ?? 0,
      checksumValid: expectedHash.isEmpty || expectedHash == actualHash,
    );
  }

  /// Restores database rows atomically and replaces private photos from the verified `.zip`.
  Future<void> restoreBackup(String zipPath) async {
    final file = File(zipPath);
    if (!await file.exists()) {
      throw BackupException('Backup file could not be found.');
    }
    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final manifestFile = archive.findFile('manifest.json');
    final dataFile = archive.findFile('data.json');
    if (manifestFile == null || dataFile == null) {
      throw BackupException('This file is not a valid KeyKeeper backup.');
    }

    final manifest = jsonDecode(utf8.decode(_readArchiveBytes(manifestFile))) as Map<String, dynamic>;
    final dataBytes = _readArchiveBytes(dataFile);
    final expectedHash = (manifest['data_sha256'] as String?) ?? '';
    final actualHash = sha256.convert(dataBytes).toString();
    if (expectedHash.isNotEmpty && expectedHash != actualHash) {
      throw BackupException('Backup integrity check failed. The file may be corrupted.');
    }

    final rawTables = jsonDecode(utf8.decode(dataBytes)) as Map<String, dynamic>;
    final tables = <String, List<Map<String, Object?>>>{};
    for (final entry in rawTables.entries) {
      final list = entry.value;
      if (list is List) {
        tables[entry.key] = list
            .whereType<Map>()
            .map((m) => m.map((k, v) => MapEntry(k.toString(), v as Object?)))
            .toList();
      }
    }

    final photosByName = <String, Uint8List>{};
    for (final entry in archive.files) {
      if (entry.isFile && entry.name.startsWith('photos/')) {
        final fileName = p.basename(entry.name);
        if (fileName.isNotEmpty && !fileName.startsWith('.')) {
          photosByName[fileName] = _readArchiveBytes(entry);
        }
      }
    }

    // Restore SQLite inside an atomic transaction first.
    await dbService.importAllTablesAtomically(tables);
    // Replace private photos directory cleanly.
    await photoService.replaceAllPhotos(photosByName);
  }

  Future<List<BackupInfo>> listLocalBackups() async {
    final dir = await getBackupsDir();
    final entities = await dir.list().toList();
    final backups = <BackupInfo>[];
    for (final entity in entities) {
      if (entity is File && entity.path.toLowerCase().endsWith('.zip')) {
        try {
          final preview = await inspectBackup(entity.path);
          backups.add(
            BackupInfo(
              filePath: entity.path,
              fileName: p.basename(entity.path),
              createdAt: preview.createdAt,
              sizeBytes: await entity.length(),
              roomCount: preview.rooms,
              itemCount: preview.items,
              photoCount: preview.photos,
            ),
          );
        } catch (_) {
          backups.add(
            BackupInfo(
              filePath: entity.path,
              fileName: p.basename(entity.path),
              createdAt: await entity.lastModified(),
              sizeBytes: await entity.length(),
            ),
          );
        }
      }
    }
    backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return backups;
  }

  Future<void> deleteLocalBackup(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Uint8List _readArchiveBytes(ArchiveFile file) => file.content;
}
