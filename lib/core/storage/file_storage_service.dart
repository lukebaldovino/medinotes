import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class FileStorageService {
  FileStorageService._internal();
  static final FileStorageService instance = FileStorageService._internal();

  static const String _recordsDirectoryName = 'medical_records_files';
  static const String _profileImagesDirectoryName = 'profile_images';

  /// Returns (and creates if needed) a managed subdirectory of the app documents directory.
  Future<Directory> _getManagedDirectory(String name) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDocDir.path, name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Returns the base directory for storing managed records files.
  Future<Directory> _getRecordsDirectory() => _getManagedDirectory(_recordsDirectoryName);

  /// Copies a picked photo into managed storage as the patient's profile picture.
  /// Every save gets a new timestamped name so Flutter's image cache never
  /// shows a stale photo. Returns the *relative path* (e.g. `profile_images/avatar_123.jpg`).
  Future<String> saveProfileImage({required File sourceFile}) async {
    final dir = await _getManagedDirectory(_profileImagesDirectoryName);
    final extension = p.extension(sourceFile.path).isEmpty ? '.jpg' : p.extension(sourceFile.path);
    final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}$extension';
    await sourceFile.copy(p.join(dir.path, fileName));
    return p.join(_profileImagesDirectoryName, fileName);
  }

  /// Copies a user-selected file into the managed application documents directory.
  /// Returns the *relative path* from the application documents directory (e.g. `medical_records_files/record_123_test.pdf`).
  /// Storing relative paths protects against sandbox path changes across iOS/Android reboots or updates.
  Future<String> saveDocumentFile({
    required File sourceFile,
    required String originalFileName,
  }) async {
    final recordsDir = await _getRecordsDirectory();

    // Sanitize file name and create unique timestamped name
    final extension = p.extension(originalFileName);
    final baseName = p.basenameWithoutExtension(originalFileName).replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final uniqueFileName = '${baseName}_${DateTime.now().millisecondsSinceEpoch}$extension';

    final targetPath = p.join(recordsDir.path, uniqueFileName);
    await sourceFile.copy(targetPath);

    // Return relative path
    return p.join(_recordsDirectoryName, uniqueFileName);
  }

  /// Resolves a stored relative path into an absolute [File] object for reading/opening.
  Future<File> resolveFile(String relativePath) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final absolutePath = p.join(appDocDir.path, relativePath);
    return File(absolutePath);
  }

  /// Checks if a file exists on disk given its relative path.
  Future<bool> fileExists(String? relativePath) async {
    if (relativePath == null || relativePath.trim().isEmpty) return false;
    try {
      final file = await resolveFile(relativePath);
      return await file.exists();
    } catch (_) {
      return false;
    }
  }

  /// Deletes a file from the managed storage if it exists.
  Future<void> deleteFile(String? relativePath) async {
    if (relativePath == null || relativePath.trim().isEmpty) return;
    try {
      final file = await resolveFile(relativePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore deletion failure if file is already missing
    }
  }

  /// Formats byte size into human readable string (e.g. 1.2 MB).
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
