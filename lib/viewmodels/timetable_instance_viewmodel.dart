import 'package:flutter/material.dart';
import '../data/repositories/timetable_instance_repository.dart';
import '../data/models/timetable_instance.dart';
import '../data/models/lecture.dart';

/// ViewModel for TimetableInstance management
/// Handles business logic for managing multiple timetables
class TimetableInstanceViewModel extends ChangeNotifier {
  final TimetableInstanceRepository _repository;

  TimetableInstance? _activeTimetable;
  List<TimetableInstance> _allTimetables = [];
  bool _isLoading = false;
  String? _error;

  TimetableInstanceViewModel(
    this._repository,
  );

  // Getters
  TimetableInstance? get activeTimetable => _activeTimetable;
  List<TimetableInstance> get allTimetables => _allTimetables;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all timetable instances and active one
  Future<void> loadTimetables() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _allTimetables = await _repository.getAllTimetableInstances();
      _activeTimetable = await _repository.getActiveTimetableInstance();

      // Update lecture counts
      for (final timetable in _allTimetables) {
        await _repository.updateLectureCount(timetable.id);
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load timetables: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Create a new timetable instance
  Future<TimetableInstance?> createTimetableInstance({
    required String name,
    String? sourceFilePath,
    String? sourceFileName,
    bool setAsActive = true,
  }) async {
    try {
      _error = null;
      notifyListeners();

      // If setting as active, deactivate others first
      if (setAsActive) {
        final currentActive = await _repository.getActiveTimetableInstance();
        if (currentActive != null) {
          currentActive.isActive = false;
          await _repository.saveTimetableInstance(currentActive);
        }
      }

      final instance = TimetableInstance.create(
        name: name,
        sourceFilePath: sourceFilePath,
        sourceFileName: sourceFileName,
        isActive: setAsActive,
        status: TimetableStatus.draft,
      );

      final id = await _repository.saveTimetableInstance(instance);
      instance.id = id;

      if (setAsActive) {
        _activeTimetable = instance;
      }

      await loadTimetables();
      return instance;
    } catch (e) {
      _error = 'Failed to create timetable: $e';
      notifyListeners();
      return null;
    }
  }

  /// Update timetable instance name
  Future<bool> updateTimetableName(int instanceId, String newName) async {
    try {
      _error = null;
      notifyListeners();

      final instance = await _repository.getTimetableInstanceById(instanceId);
      if (instance == null) {
        _error = 'Timetable not found';
        notifyListeners();
        return false;
      }

      instance.update(name: newName);
      await _repository.saveTimetableInstance(instance);

      if (instance.isActive) {
        _activeTimetable = instance;
      }

      await loadTimetables();
      return true;
    } catch (e) {
      _error = 'Failed to update timetable: $e';
      notifyListeners();
      return false;
    }
  }

  /// Set a timetable as active
  Future<bool> setActiveTimetable(int instanceId) async {
    try {
      _error = null;
      notifyListeners();

      final success = await _repository.setActiveTimetableInstance(instanceId);
      if (success) {
        await loadTimetables();
      } else {
        _error = 'Failed to set active timetable';
        notifyListeners();
      }
      return success;
    } catch (e) {
      _error = 'Failed to set active timetable: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a timetable instance
  Future<bool> deleteTimetableInstance(
    int instanceId, {
    bool deleteLectures = false,
  }) async {
    try {
      _error = null;
      notifyListeners();

      final success = await _repository.deleteTimetableInstance(
        instanceId,
        deleteLectures: deleteLectures,
      );

      if (success) {
        // If deleted timetable was active, clear active
        if (_activeTimetable?.id == instanceId) {
          _activeTimetable = null;
        }
        await loadTimetables();
      }

      return success;
    } catch (e) {
      _error = 'Failed to delete timetable: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get lectures for active timetable
  Future<List<Lecture>> getActiveTimetableLectures() async {
    if (_activeTimetable == null) {
      return [];
    }
    return await _repository.getLecturesForTimetable(_activeTimetable!.id);
  }

  /// Get lectures for a specific timetable
  Future<List<Lecture>> getLecturesForTimetable(int instanceId) async {
    return await _repository.getLecturesForTimetable(instanceId);
  }

  /// Update lecture count for a timetable
  Future<void> refreshLectureCount(int instanceId) async {
    await _repository.updateLectureCount(instanceId);
    await loadTimetables();
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
