import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'pdf_document_model.dart';

const String _lastPagePrefix = 'pdf_last_page_';
const String _recentListKey = 'pdf_recent_list';
const int _maxRecentCount = 10;
const String _logTag = 'PdfReader';

/// Repository for PDF reader data: document metadata, last-opened page per file,
/// and a recent documents list (max 10) for the hub.
class RecentPdfRepository {
  RecentPdfRepository();

  static String _keyForPath(String path) => '$_lastPagePrefix${path.hashCode.abs()}';

  /// Recent documents list (newest first). Filters out files that no longer exist.
  Future<List<PdfDocumentModel>> getRecentDocuments() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentListKey);
      if (json == null || json.isEmpty) return [];
      final list = jsonDecode(json) as List<dynamic>? ?? [];
      final models = <PdfDocumentModel>[];
      for (final e in list) {
        if (e is! Map<String, dynamic>) continue;
        final path = e['path'] as String?;
        final name = e['name'] as String?;
        final lastPage = e['lastPage'] as int?;
        final lastOpenedAtStr = e['lastOpenedAt'] as String?;
        if (path == null || path.isEmpty || name == null) continue;
        final lastOpenedAt = lastOpenedAtStr != null
            ? DateTime.tryParse(lastOpenedAtStr)
            : null;
        models.add(PdfDocumentModel(
          id: path.hashCode.abs().toString(),
          filePath: path,
          displayName: name,
          lastOpenedPage: lastPage,
          lastOpenedAt: lastOpenedAt,
        ));
      }
      final existing = <PdfDocumentModel>[];
      for (final m in models) {
        if (File(m.filePath).existsSync()) existing.add(m);
      }
      if (existing.length != models.length) {
        await _saveRecentList(existing);
      }
      return existing;
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveRecentList(List<PdfDocumentModel> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(list.map((m) => {
        'path': m.filePath,
        'name': m.displayName,
        'lastPage': m.lastOpenedPage ?? 1,
        'lastOpenedAt': m.lastOpenedAt?.toIso8601String(),
      }).toList());
      await prefs.setString(_recentListKey, encoded);
    } catch (_) {}
  }

  /// Add or move document to front of recents; cap at [_maxRecentCount].
  Future<void> addOrUpdateRecent(String filePath, String displayName, int lastPage) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentListKey);
      final list = json != null && json.isNotEmpty
          ? (jsonDecode(json) as List<dynamic>? ?? [])
          : <dynamic>[];
      final now = DateTime.now().toIso8601String();
      final maps = list.cast<Map<String, dynamic>>();
      maps.removeWhere((m) => (m['path'] as String?) == filePath);
      maps.insert(0, {
        'path': filePath,
        'name': displayName,
        'lastPage': lastPage,
        'lastOpenedAt': now,
      });
      final trimmed = maps.take(_maxRecentCount).toList();
      await prefs.setString(_recentListKey, jsonEncode(trimmed));
    } catch (_) {}
  }

  /// Remove a document from the recent list by file path.
  Future<void> removeFromRecents(String filePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentListKey);
      if (json == null || json.isEmpty) return;
      final list = jsonDecode(json) as List<dynamic>? ?? [];
      final maps = list.cast<Map<String, dynamic>>();
      maps.removeWhere((m) => (m['path'] as String?) == filePath);
      await prefs.setString(_recentListKey, jsonEncode(maps));
    } catch (_) {}
  }

  /// Update last opened page and time for a path in the recent list.
  Future<void> updateLastPageInRecent(String filePath, int page) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentListKey);
      if (json == null || json.isEmpty) return;
      final list = jsonDecode(json) as List<dynamic>? ?? [];
      final maps = list.cast<Map<String, dynamic>>();
      final idx = maps.indexWhere((m) => (m['path'] as String?) == filePath);
      if (idx < 0) return;
      maps[idx]['lastPage'] = page;
      maps[idx]['lastOpenedAt'] = DateTime.now().toIso8601String();
      await prefs.setString(_recentListKey, jsonEncode(maps));
    } catch (_) {}
  }

  /// Load document metadata from file (path, name, size). Does not read PDF contents.
  Future<PdfDocumentModel?> getDocumentMetadata(File file) async {
    if (!file.existsSync()) {
      if (kDebugMode) debugPrint('[$_logTag] getDocumentMetadata: file not found');
      return null;
    }
    final path = file.path;
    final bytes = await file.length();
    if (kDebugMode) debugPrint('[$_logTag] getDocumentMetadata: path=$path size=${bytes ~/ 1024}KB');
    final name = p.basename(path);
    final id = path.hashCode.abs().toString();
    return PdfDocumentModel(
      id: id,
      filePath: path,
      displayName: name,
      pageCount: null,
      lastOpenedPage: null,
      fileSizeBytes: bytes,
      lastOpenedAt: DateTime.now(),
    );
  }

  /// Last opened page for the given file path (1-based). Returns null if never saved.
  Future<int?> getLastOpenedPage(String filePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_keyForPath(filePath));
    } catch (_) {
      return null;
    }
  }

  /// Persist last opened page for the given path.
  Future<void> setLastOpenedPage(String filePath, int page) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyForPath(filePath), page);
    } catch (_) {}
  }
}
