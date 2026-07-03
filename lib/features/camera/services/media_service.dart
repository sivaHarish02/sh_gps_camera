import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:saver_gallery/saver_gallery.dart';
import '../../../core/constants/app_constants.dart';

class MediaService {
  // Cached directory path to avoid repeated async stat calls on every save
  String? _cachedDirPath;

  Future<String> _getAppDirectory() async {
    if (_cachedDirPath != null) return _cachedDirPath!;

    Directory? directory;
    if (Platform.isAndroid) {
      directory = await getExternalStorageDirectory();
      String newPath = '';
      final paths = directory!.path.split('/');
      for (final folder in paths.skip(1)) {
        if (folder == 'Android') break;
        newPath += '/$folder';
      }
      newPath = '$newPath/Pictures/${AppConstants.mediaDirectoryName}';
      directory = Directory(newPath);
    } else {
      directory = await getApplicationDocumentsDirectory();
      directory = Directory('${directory.path}/${AppConstants.mediaDirectoryName}');
    }

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    _cachedDirPath = directory.path;
    return _cachedDirPath!;
  }

  /// Saves a photo file to the device gallery using MediaStore (Android 10+).
  /// Retries once automatically if the first attempt fails.
  Future<File?> savePhoto(File imageFile, {bool retry = true}) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final now = DateTime.now();
      final dateStr = DateFormat('yyyyMMdd_HHmmss').format(now);
      final fileName = 'IMG_$dateStr.jpg';

      // saver_gallery inserts directly into MediaStore and triggers the media
      // scanner, so the image appears instantly in the system Gallery app.
      final result = await SaverGallery.saveImage(
        bytes,
        quality: 100,
        fileName: fileName,
        albumPath: AppConstants.mediaDirectoryName,
        skipIfExists: false,
      );

      if (result.isSuccess) {
        // Keep a local copy so the in-app gallery can read it by file path.
        final dirPath = await _getAppDirectory();
        final localFile = File('$dirPath/$fileName');
        await localFile.writeAsBytes(bytes, flush: true);
        return localFile;
      } else {
        debugPrint('SaverGallery save failed: ${result.errorMessage}');
        if (retry) return savePhoto(imageFile, retry: false);
        return null;
      }
    } catch (e) {
      debugPrint('Error saving photo: $e');
      if (retry) {
        try {
          return savePhoto(imageFile, retry: false);
        } catch (_) {}
      }
      return null;
    }
  }

  /// Returns all locally saved media files, newest first.
  /// Uses async I/O to avoid blocking the render thread.
  Future<List<File>> getSavedMedia() async {
    try {
      final dirPath = await _getAppDirectory();
      final dir = Directory(dirPath);
      if (!await dir.exists()) return [];

      // list() is fully async — does NOT block the UI thread
      final entities = await dir.list().toList();
      final files = entities.whereType<File>().toList();

      // Sort newest first using async FileStat
      final stats = await Future.wait(files.map((f) => f.stat()));
      final indexed = List.generate(files.length, (i) => (files[i], stats[i]));
      indexed.sort((a, b) => b.$2.modified.compareTo(a.$2.modified));
      return indexed.map((e) => e.$1).toList();
    } catch (e) {
      debugPrint('Error getting saved media: $e');
      return [];
    }
  }
}
