import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'recent_background_image.dart';

const String _recentListKey = 'background_remover_recent_list';
const int _maxRecentCount = 10;

/// Persists and loads recent background-remover images (path + timestamp).
/// Uses SharedPreferences; keeps last [_maxRecentCount] items, newest first.
class RecentBackgroundImageRepository {
  RecentBackgroundImageRepository();

  /// Returns recent images (newest first). Drops entries whose file no longer exists.
  Future<List<RecentBackgroundImage>> getRecents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentListKey);
      if (json == null || json.isEmpty) return [];
      final list = jsonDecode(json) as List<dynamic>? ?? [];
      final models = <RecentBackgroundImage>[];
      for (final e in list) {
        if (e is! Map<String, dynamic>) continue;
        final model = RecentBackgroundImage.fromJson(e);
        if (model != null) models.add(model);
      }
      final existing = models.where((m) => File(m.path).existsSync()).toList();
      if (existing.length != models.length) {
        await _save(existing);
      }
      return existing;
    } catch (_) {
      return [];
    }
  }

  /// Adds or moves [path] to front of recents with current timestamp; caps at [_maxRecentCount].
  Future<void> addRecent(String path) async {
    if (path.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentListKey);
      final list = json != null && json.isNotEmpty
          ? (jsonDecode(json) as List<dynamic>? ?? [])
          : <dynamic>[];
      final maps = list.cast<Map<String, dynamic>>();
      maps.removeWhere((m) => (m['path'] as String?) == path);
      maps.insert(0, {
        'path': path,
        'timestamp': DateTime.now().toIso8601String(),
      });
      final trimmed = maps.take(_maxRecentCount).toList();
      await prefs.setString(_recentListKey, jsonEncode(trimmed));
    } catch (_) {}
  }

  Future<void> _save(List<RecentBackgroundImage> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
      await prefs.setString(_recentListKey, encoded);
    } catch (_) {}
  }
}
