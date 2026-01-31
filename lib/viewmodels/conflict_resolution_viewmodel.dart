import 'package:flutter/material.dart';
import '../data/models/lecture.dart';
import '../data/repositories/lecture_repository.dart';
import '../models/conflict_model.dart';
import '../services/conflict_detection_service.dart';

/// ViewModel for managing conflict detection and resolution
class ConflictResolutionViewModel extends ChangeNotifier {
  final LectureRepository _lectureRepository;

  List<Conflict> _conflicts = [];
  List<Resolution> _suggestions = [];
  bool _isAnalyzing = false;
  ScheduleValidation? _validation;
  String? _error;

  ConflictResolutionViewModel(this._lectureRepository);

  // Getters
  List<Conflict> get conflicts => _conflicts;
  List<Resolution> get suggestions => _suggestions;
  bool get isAnalyzing => _isAnalyzing;
  ScheduleValidation? get validation => _validation;
  String? get error => _error;

  /// Analyze schedule for conflicts
  Future<void> analyzeSchedule(List<Lecture> lectures) async {
    try {
      _isAnalyzing = true;
      _error = null;
      notifyListeners();

      // Detect conflicts
      _conflicts = ConflictDetectionService.detectConflicts(lectures);

      // Generate suggestions for each conflict
      _suggestions = [];
      for (final conflict in _conflicts) {
        final resolutions = ConflictDetectionService.suggestResolutions(
          conflict,
          lectures,
        );
        _suggestions.addAll(resolutions);
      }

      // Validate schedule
      _validation = ConflictDetectionService.validateSchedule(lectures);

      _isAnalyzing = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to analyze schedule: $e';
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  /// Get suggestions for a specific conflict
  List<Resolution> getSuggestionsForConflict(Conflict conflict) {
    return _suggestions
        .where((s) => s.conflict == conflict)
        .toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
  }

  /// Apply a resolution to fix a conflict
  /// Note: For unsaved lectures (negative IDs), this updates the lecture in the list
  /// For saved lectures (positive IDs), this saves to database
  Future<bool> applyResolution(
    Resolution resolution,
    List<Lecture> allLectures,
  ) async {
    try {
      _error = null;
      notifyListeners();

      final changes = resolution.changes;
      final lectureId = changes['lectureId'] as int?;

      if (lectureId == null) {
        _error = 'Invalid resolution: lecture ID missing';
        notifyListeners();
        return false;
      }

      // Find the lecture to update
      final lectureIndex = allLectures.indexWhere((l) => l.id == lectureId);
      if (lectureIndex == -1) {
        _error = 'Lecture not found';
        notifyListeners();
        return false;
      }

      final lecture = allLectures[lectureIndex];

      // Apply changes
      if (changes.containsKey('dayOfWeek')) {
        lecture.dayOfWeek = changes['dayOfWeek'] as int;
      }
      if (changes.containsKey('startTime')) {
        lecture.startTime = changes['startTime'] as int;
      }
      if (changes.containsKey('endTime')) {
        lecture.endTime = changes['endTime'] as int;
      }
      if (changes.containsKey('room')) {
        lecture.room = changes['room'] as String?;
      }

      lecture.updatedAt = DateTime.now();

      // Only save to database if lecture is already saved (positive ID)
      // For unsaved lectures (negative IDs), just update in memory
      if (lecture.id > 0) {
        await _lectureRepository.saveLecture(lecture);
      }

      // Update the lecture in the list
      allLectures[lectureIndex] = lecture;

      // Re-analyze to update conflicts
      await analyzeSchedule(allLectures);

      return true;
    } catch (e) {
      _error = 'Failed to apply resolution: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete one of the conflicting lectures
  /// Note: For unsaved lectures (negative IDs), this removes from memory only
  /// For saved lectures (positive IDs), this deletes from database
  Future<bool> deleteConflictingLecture(
    Conflict conflict,
    bool deleteFirst, // true = delete lecture1, false = delete lecture2
    List<Lecture> allLectures, // Pass the list to remove from
  ) async {
    try {
      _error = null;
      notifyListeners();

      final lectureToDelete = deleteFirst ? conflict.lecture1 : conflict.lecture2;

      // Only delete from database if lecture is saved (positive ID)
      if (lectureToDelete.id > 0) {
        await _lectureRepository.deleteLecture(lectureToDelete.id);
      }

      // Remove from the lectures list
      allLectures.removeWhere((l) => l.id == lectureToDelete.id);

      // Remove from conflicts list
      _conflicts.removeWhere((c) => 
          c.lecture1.id == lectureToDelete.id || 
          c.lecture2.id == lectureToDelete.id);

      // Remove related suggestions
      _suggestions.removeWhere((s) => 
          s.conflict.lecture1.id == lectureToDelete.id || 
          s.conflict.lecture2.id == lectureToDelete.id);

      // Re-analyze to update conflicts
      await analyzeSchedule(allLectures);

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete lecture: $e';
      notifyListeners();
      return false;
    }
  }

  /// Clear all conflicts (user chose to ignore)
  void clearConflicts() {
    _conflicts.clear();
    _suggestions.clear();
    _validation = null;
    notifyListeners();
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
