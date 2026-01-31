import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/file_storage_service.dart';
import '../models/timetable_file_model.dart';

/// ViewModel for Timetable Upload
/// Handles file picking, saving, and preview
class TimetableUploadViewModel extends ChangeNotifier {
  final FileStorageService _fileStorageService;
  static const String _renamedFilesKey = 'timetable_file_renames';

  List<TimetableFileModel> _uploadedFiles = [];
  bool _isLoading = false;
  String? _error;

  TimetableUploadViewModel(this._fileStorageService);

  // Getters
  List<TimetableFileModel> get uploadedFiles => _uploadedFiles;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Get renamed display names from SharedPreferences
  Future<Map<String, String>> _getRenamedFiles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final renamedJson = prefs.getString(_renamedFilesKey);
      if (renamedJson == null) return {};
      
      // Parse JSON: {"filePath1": "displayName1", "filePath2": "displayName2"}
      final Map<String, dynamic> decoded = jsonDecode(renamedJson);
      return Map<String, String>.from(decoded);
    } catch (e) {
      return {};
    }
  }

  /// Save renamed display names to SharedPreferences
  Future<void> _saveRenamedFiles(Map<String, String> renamedFiles) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Convert map to JSON string
      final jsonString = jsonEncode(renamedFiles);
      await prefs.setString(_renamedFilesKey, jsonString);
    } catch (e) {
      // Silently fail - renaming will still work in memory
    }
  }

  /// Load all uploaded files
  Future<void> loadFiles() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final files = await _fileStorageService.getAllTimetableFiles();
      final renamedFiles = await _getRenamedFiles();
      _uploadedFiles = [];

      for (final file in files) {
        final fileSize = await _fileStorageService.getFileSize(file.path);
        // Check if this file has a renamed display name
        final displayName = renamedFiles[file.path] ?? file.path.split('/').last;
        
        _uploadedFiles.add(
          TimetableFileModel.fromFile(
            filePath: file.path,
            fileName: displayName, // Use renamed name if available
            fileSizeBytes: fileSize,
          ),
        );
      }

      // Sort by creation date (newest first)
      _uploadedFiles.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load files: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Save a file from source path
  Future<TimetableFileModel?> saveFile({
    required File sourceFile,
    required String originalFileName,
  }) async {
    try {
      _error = null;
      notifyListeners();

      final fileName = _fileStorageService.generateFileName(
        originalFileName,
        prefix: 'timetable',
      );

      final savedPath = await _fileStorageService.saveFile(
        sourceFile: sourceFile,
        fileName: fileName,
      );

      final fileSize = await _fileStorageService.getFileSize(savedPath);
      final fileModel = TimetableFileModel.fromFile(
        filePath: savedPath,
        fileName: fileName,
        fileSizeBytes: fileSize,
      );

      _uploadedFiles.insert(0, fileModel);
      notifyListeners();

      return fileModel;
    } catch (e) {
      _error = 'Failed to save file: $e';
      notifyListeners();
      return null;
    }
  }

  /// Delete a file
  Future<bool> deleteFile(TimetableFileModel fileModel) async {
    try {
      _error = null;
      notifyListeners();

      final success = await _fileStorageService.deleteFile(fileModel.filePath);
      
      if (success) {
        _uploadedFiles.remove(fileModel);
        notifyListeners();
      }

      return success;
    } catch (e) {
      _error = 'Failed to delete file: $e';
      notifyListeners();
      return false;
    }
  }

  /// Rename a file (updates both storage and in-memory model)
  Future<bool> renameFile(
    TimetableFileModel fileModel,
    String newDisplayName,
  ) async {
    try {
      _error = null;
      notifyListeners();

      // Preserve original extension in the *display* name,
      // but keep the underlying file path unchanged for stability.
      final originalExt = p.extension(fileModel.fileName);
      String safeName = newDisplayName.trim();
      if (safeName.isEmpty) {
        return false;
      }
      if (!safeName.toLowerCase().endsWith(originalExt.toLowerCase())) {
        safeName = '$safeName$originalExt';
      }

      // Update in-memory model
      final index = _uploadedFiles.indexWhere((f) => f.id == fileModel.id);
      if (index != -1) {
        _uploadedFiles[index] = TimetableFileModel(
          id: fileModel.id,
          fileName: safeName,
          filePath: fileModel.filePath,
          fileType: fileModel.fileType,
          fileSizeBytes: fileModel.fileSizeBytes,
          createdAt: fileModel.createdAt,
          processedAt: fileModel.processedAt,
        );
      }

      // Persist renamed display name to SharedPreferences
      final renamedFiles = await _getRenamedFiles();
      renamedFiles[fileModel.filePath] = safeName;
      await _saveRenamedFiles(renamedFiles);

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to rename file: $e';
      notifyListeners();
      return false;
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}




