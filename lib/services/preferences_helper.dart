import 'package:shared_preferences/shared_preferences.dart';

/// PreferencesHelper provides simple getter/setter methods for app preferences
/// Uses SharedPreferences for lightweight key-value storage
/// Separate from ISAR models - only handles simple boolean flags
class PreferencesHelper {
  // Preference keys
  static const String _keyHasSeenOnboarding = 'has_seen_onboarding';
  static const String _keyHasSeenTaskDemo = 'has_seen_task_demo';
  static const String _keyHasAddedTimetable = 'has_added_timetable';

  /// Get whether the user has seen the onboarding screen
  /// Returns false if not set (default)
  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasSeenOnboarding) ?? false;
  }

  /// Set whether the user has seen the onboarding screen
  Future<void> setHasSeenOnboarding(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasSeenOnboarding, value);
  }

  /// Get whether the user has seen the task demo
  /// Returns false if not set (default)
  Future<bool> hasSeenTaskDemo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasSeenTaskDemo) ?? false;
  }

  /// Set whether the user has seen the task demo
  Future<void> setHasSeenTaskDemo(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasSeenTaskDemo, value);
  }

  /// Get whether the user has added a timetable entry
  /// Returns false if not set (default)
  Future<bool> hasAddedTimetable() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasAddedTimetable) ?? false;
  }

  /// Set whether the user has added a timetable entry
  Future<void> setHasAddedTimetable(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasAddedTimetable, value);
  }

  /// Clear all preference flags
  /// Useful for testing or resetting user preferences
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHasSeenOnboarding);
    await prefs.remove(_keyHasSeenTaskDemo);
    await prefs.remove(_keyHasAddedTimetable);
  }

  /// Reset onboarding flag only
  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHasSeenOnboarding);
  }

  /// Reset task demo flag only
  Future<void> resetTaskDemo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHasSeenTaskDemo);
  }

  /// Reset timetable flag only
  Future<void> resetTimetable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyHasAddedTimetable);
  }
}




