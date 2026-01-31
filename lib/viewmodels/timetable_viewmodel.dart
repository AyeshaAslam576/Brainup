import 'dart:async';
import 'package:flutter/material.dart';
import '../data/repositories/lecture_repository.dart';
import '../data/repositories/subject_repository.dart';
import '../data/repositories/timetable_instance_repository.dart';
import '../data/models/lecture.dart';
import '../data/models/subject.dart';
import '../services/preferences_helper.dart';

/// ViewModel for Timetable Management
/// Handles business logic for managing lectures and subjects
class TimetableViewModel extends ChangeNotifier {
  final LectureRepository _lectureRepository;
  final SubjectRepository _subjectRepository;
  final PreferencesHelper _preferencesHelper;
  final TimetableInstanceRepository? _timetableInstanceRepository;

  List<Lecture> _lectures = [];
  List<Subject> _subjects = [];
  bool _isLoading = false;
  String? _error;

  TimetableViewModel(
    this._lectureRepository,
    this._subjectRepository,
    this._preferencesHelper, [
    this._timetableInstanceRepository,
  ]);

  // Getters
  List<Lecture> get lectures => _lectures;
  List<Subject> get subjects => _subjects;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load all lectures and subjects
  /// If timetable instance repository is available, only loads lectures from active timetable
  Future<void> loadData() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Load subjects first
      _subjects = await _subjectRepository.getAllSubjects();

      // Load lectures - filter by active timetable if available
      final repository = _timetableInstanceRepository;
      if (repository != null) {
        final activeTimetable = await repository.getActiveTimetableInstance();
        
        if (activeTimetable != null) {
          // Only load lectures from active timetable
          _lectures = await repository.getLecturesForTimetable(activeTimetable.id);
        } else {
          // No active timetable - load all lectures (backward compatibility)
          _lectures = await _lectureRepository.getAllLectures();
        }
      } else {
        // No timetable instance repository - load all lectures (backward compatibility)
        _lectures = await _lectureRepository.getAllLectures();
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load timetable: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get lectures for a specific day (1-7, where 1 = Monday, 7 = Sunday)
  List<Lecture> getLecturesForDay(int dayOfWeek) {
    return _lectures
        .where((lecture) => lecture.dayOfWeek == dayOfWeek)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Save a lecture (create or update)
  /// Auto-creates subject if it doesn't exist
  Future<bool> saveLecture({
    required String subjectName,
    required int dayOfWeek,
    required int startTime,
    required int endTime,
    String? room,
    required LectureType type,
    int? lectureId, // If provided, update existing lecture
    int? timetableInstanceId, // Link to timetable instance
  }) async {
    try {
      _error = null;
      notifyListeners();

      // Find or create subject
      Subject subject = _subjects.firstWhere(
        (s) => s.name == subjectName,
        orElse: () => Subject.create(name: subjectName),
      );

      // If subject is new, save it first
      if (subject.id <= 0) {
        await _subjectRepository.saveSubject(subject);
        await loadData(); // Reload to get the new subject's ID
        // Find the saved subject (should exist now)
        final savedSubject = _subjects.firstWhere(
          (s) => s.name == subjectName,
          orElse: () => subject, // Fallback to the subject we just created
        );
        subject = savedSubject;
      }

      // Create or update lecture
      Lecture lecture;
      if (lectureId != null) {
        // Update existing lecture
        final existingLecture = await _lectureRepository.getLectureById(lectureId);
        if (existingLecture == null) {
          _error = 'Lecture not found';
          notifyListeners();
          return false;
        }
        existingLecture.subjectId = subject.id;
        existingLecture.subjectName = subjectName;
        existingLecture.dayOfWeek = dayOfWeek;
        existingLecture.startTime = startTime;
        existingLecture.endTime = endTime;
        existingLecture.room = room;
        existingLecture.type = type;
        if (timetableInstanceId != null) {
          existingLecture.timetableInstanceId = timetableInstanceId;
        }
        existingLecture.updatedAt = DateTime.now();
        lecture = existingLecture;
      } else {
        // Create new lecture
        lecture = Lecture.create(
          subjectId: subject.id,
          subjectName: subjectName,
          dayOfWeek: dayOfWeek,
          startTime: startTime,
          endTime: endTime,
          room: room,
          type: type,
          timetableInstanceId: timetableInstanceId,
        );
      }

      // Save lecture
      await _lectureRepository.saveLecture(lecture);

      // Update hasAddedTimetable flag
      await _preferencesHelper.setHasAddedTimetable(true);

      // Reload data
      await loadData();

      return true;
    } catch (e) {
      _error = 'Failed to save lecture: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a lecture
  Future<bool> deleteLecture(int lectureId) async {
    try {
      _error = null;
      notifyListeners();

      await _lectureRepository.deleteLecture(lectureId);
      await loadData();

      return true;
    } catch (e) {
      _error = 'Failed to delete lecture: $e';
      notifyListeners();
      return false;
    }
  }

  /// Convert DateTime to minutes since midnight
  static int timeToMinutes(DateTime time) {
    return time.hour * 60 + time.minute;
  }

  /// Convert minutes since midnight to TimeOfDay
  static TimeOfDay minutesToTimeOfDay(int minutes) {
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  /// Format minutes to 12-hour format with AM/PM
  static String formatTime(int minutes) {
    final totalMinutes = minutes % (24 * 60);
    final hour24 = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;
    final isPm = hour24 >= 12;
    final hour12 = (hour24 % 12 == 0) ? 12 : (hour24 % 12);
    final period = isPm ? 'PM' : 'AM';
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }
}




