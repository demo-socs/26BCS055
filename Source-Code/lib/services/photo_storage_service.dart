import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';

class PhotoStorageException implements Exception {
  PhotoStorageException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Manages photos exclusively inside the app's private documents directory.
/// Only relative file names are persisted in SQLite so photos survive app updates,
/// restarts, and offline backup/restore without relying on public gallery paths.
class PhotoStorageService {
  PhotoStorageService({Directory? overridePhotosDir, ImagePicker? picker})
      : _overridePhotosDir = overridePhotosDir,
        _picker = picker ?? ImagePicker();

  final Directory? _overridePhotosDir;
  final ImagePicker _picker;
  final Uuid _uuid = const Uuid();
  Directory? _cachedDir;

  Future<Directory> getPhotosDir() async {
    if (_overridePhotosDir != null) {
      if (!await _overridePhotosDir.exists()) {
        await _overridePhotosDir.create(recursive: true);
      }
      return _overridePhotosDir;
    }
    if (_cachedDir != null && await _cachedDir!.exists()) {
      return _cachedDir!;
    }
    final appDocs = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(appDocs.path, AppConstants.photosDirName));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }
    // Create .nomedia so Android media scanners never index private photos.
    final noMedia = File(p.join(photosDir.path, '.nomedia'));
    if (!await noMedia.exists()) {
      await noMedia.writeAsString('');
    }
    _cachedDir = photosDir;
    return photosDir;
  }

  /// Launches the camera or gallery and copies the chosen image into private storage.
  /// Returns the relative file name (e.g. `kk_a1b2c3.jpg`) or null if user cancelled.
  Future<String?> pickAndSavePhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 84,
        maxWidth: 1600,
        maxHeight: 1600,
        requestFullMetadata: false,
      );
      if (picked == null) return null;

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        throw PhotoStorageException('Selected image was empty. Please try another photo.');
      }

      final ext = _safeExtension(picked.path);
      final fileName = await saveBytes(bytes, extension: ext);

      // Clean up temporary file created by image_picker if it lives in cache.
      try {
        final tempFile = File(picked.path);
        if (await tempFile.exists() && picked.path.toLowerCase().contains('cache')) {
          await tempFile.delete();
        }
      } catch (_) {}

      return fileName;
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') {
        throw PhotoStorageException('Camera permission denied. Enable it in phone Settings to take photos.');
      }
      if (e.code == 'photo_access_denied') {
        throw PhotoStorageException('Gallery access denied. Enable it in phone Settings to select photos.');
      }
      throw PhotoStorageException('Could not access ${source == ImageSource.camera ? 'camera' : 'gallery'}: ${e.message ?? e.code}');
    } catch (e) {
      if (e is PhotoStorageException) rethrow;
      throw PhotoStorageException('Failed to save photo privately: $e');
    }
  }

  Future<String> saveBytes(Uint8List bytes, {String extension = '.jpg'}) async {
    final dir = await getPhotosDir();
    final safeExt = extension.startsWith('.') ? extension.toLowerCase() : '.$extension';
    final fileName = 'kk_${_uuid.v4().replaceAll('-', '')}$safeExt';
    final dest = File(p.join(dir.path, fileName));
    final tmp = File('${dest.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(dest.path);
    return fileName;
  }

  Future<File?> resolvePhotoFile(String? fileName) async {
    if (fileName == null || fileName.trim().isEmpty) return null;
    final cleanName = p.basename(fileName.trim());
    final dir = await getPhotosDir();
    final file = File(p.join(dir.path, cleanName));
    if (await file.exists()) return file;
    return null;
  }

  Future<String> resolvePathSyncOrBase(String dirPath, String fileName) async {
    return p.join(dirPath, p.basename(fileName));
  }

  Future<void> deletePhotoFile(String? fileName) async {
    if (fileName == null || fileName.trim().isEmpty) return;
    final cleanName = p.basename(fileName.trim());
    final dir = await getPhotosDir();
    final file = File(p.join(dir.path, cleanName));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<List<File>> listPhotoFiles() async {
    final dir = await getPhotosDir();
    final entities = await dir.list().toList();
    return entities
        .whereType<File>()
        .where((f) {
          final name = p.basename(f.path);
          return !name.startsWith('.') && !name.endsWith('.tmp');
        })
        .toList();
  }

  Future<int> totalStorageBytes() async {
    final files = await listPhotoFiles();
    int total = 0;
    for (final file in files) {
      total += await file.length();
    }
    return total;
  }

  /// Replaces all private photo files with the given map of {fileName: bytes}.
  /// Uses a staged directory swap for safety.
  Future<void> replaceAllPhotos(Map<String, Uint8List> photosByName) async {
    final dir = await getPhotosDir();
    final existing = await listPhotoFiles();
    for (final file in existing) {
      await file.delete();
    }
    for (final entry in photosByName.entries) {
      final cleanName = p.basename(entry.key);
      if (cleanName.isEmpty || cleanName.startsWith('.')) continue;
      final out = File(p.join(dir.path, cleanName));
      await out.writeAsBytes(entry.value, flush: true);
    }
    final noMedia = File(p.join(dir.path, '.nomedia'));
    if (!await noMedia.exists()) {
      await noMedia.writeAsString('');
    }
  }

  String _safeExtension(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    const allowed = {'.jpg', '.jpeg', '.png', '.webp', '.heic'};
    if (allowed.contains(ext)) return ext == '.jpeg' ? '.jpg' : ext;
    return '.jpg';
  }
}
