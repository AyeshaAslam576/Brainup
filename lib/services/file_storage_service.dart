import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

/// Service for managing file storage locally
class FileStorageService {
  static const String _timetableFolder = 'timetables';

  /// Get the directory for storing timetable files
  Future<Directory> getTimetableDirectory() async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final timetableDir = Directory(
      path.join(appDocDir.path, _timetableFolder),
    );
    
    if (!await timetableDir.exists()) {
      await timetableDir.create(recursive: true);
    }
    
    return timetableDir;
  }

  /// Save a file to the timetable directory
  /// Returns the saved file path
  Future<String> saveFile({
    required File sourceFile,
    required String fileName,
  }) async {
    final timetableDir = await getTimetableDirectory();
    final destinationPath = path.join(timetableDir.path, fileName);
    
    await sourceFile.copy(destinationPath);
    
    return destinationPath;
  }

  /// Get file by path
  Future<File?> getFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  /// Delete a file
  Future<bool> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Get all timetable files
  Future<List<File>> getAllTimetableFiles() async {
    final timetableDir = await getTimetableDirectory();
    if (!await timetableDir.exists()) {
      return [];
    }
    
    final files = timetableDir.listSync()
        .whereType<File>()
        .toList();
    
    return files;
  }

  /// Get file size in bytes
  Future<int> getFileSize(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      return await file.length();
    }
    return 0;
  }

  /// Format file size to human-readable string
  String formatFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  /// Check if file is an image
  bool isImageFile(String filePath) {
    final extension = path.extension(filePath).toLowerCase();
    return ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'].contains(extension);
  }

  /// Check if file is a PDF
  bool isPdfFile(String filePath) {
    return path.extension(filePath).toLowerCase() == '.pdf';
  }

  /// Generate a unique file name with timestamp
  String generateFileName(String originalName, {String? prefix}) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = path.extension(originalName);
    final nameWithoutExt = path.basenameWithoutExtension(originalName);
    final prefixStr = prefix != null ? '${prefix}_' : '';
    return '$prefixStr${nameWithoutExt}_$timestamp$extension';
  }

  /// Rename a stored timetable file and return the new path
  Future<String?> renameFile({
    required String oldPath,
    required String newFileName,
  }) async {
    try {
      final oldFile = File(oldPath);
      if (!await oldFile.exists()) {
        return null;
      }

      final timetableDir = await getTimetableDirectory();
      final newPath = path.join(timetableDir.path, newFileName);

      // If a file already exists at the new path, delete it to avoid errors
      final newFile = File(newPath);
      if (await newFile.exists()) {
        await newFile.delete();
      }

      final renamed = await oldFile.rename(newPath);
      return renamed.path;
    } catch (_) {
      return null;
    }
  }
}

