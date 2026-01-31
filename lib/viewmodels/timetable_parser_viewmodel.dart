import 'package:flutter/material.dart';
import '../services/timetable_parser_service.dart';
import '../models/timetable_file_model.dart';
import '../data/models/lecture.dart';
import '../viewmodels/timetable_viewmodel.dart';

/// ViewModel for parsing OCR text and creating draft lectures
class TimetableParserViewModel extends ChangeNotifier {
  final TimetableParserService _parserService;
  final TimetableViewModel _timetableViewModel;

  List<DraftLecture> _draftLectures = [];
  bool _isParsing = false;
  String? _error;
  String? _parsedText;

  TimetableParserViewModel(
    this._parserService,
    this._timetableViewModel,
  );

  // Getters
  List<DraftLecture> get draftLectures => _draftLectures;
  bool get isParsing => _isParsing;
  String? get error => _error;
  String? get parsedText => _parsedText;

  /// Parse OCR text from a file
  Future<void> parseFile(TimetableFileModel fileModel, String ocrText) async {
    try {
      _isParsing = true;
      _error = null;
      _parsedText = ocrText;
      notifyListeners();

      // Parse the text
      _draftLectures = _parserService.parseTimetableText(ocrText);

      _isParsing = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to parse timetable: $e';
      _isParsing = false;
      notifyListeners();
    }
  }

  /// Parse OCR text directly
  Future<void> parseText(String ocrText) async {
    try {
      _isParsing = true;
      _error = null;
      _parsedText = ocrText;
      notifyListeners();

      _draftLectures = _parserService.parseTimetableText(ocrText);

      _isParsing = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to parse timetable: $e';
      _isParsing = false;
      notifyListeners();
    }
  }

  /// Save a draft lecture to the timetable
  Future<bool> saveDraftLecture(DraftLecture draft) async {
    return await _timetableViewModel.saveLecture(
      subjectName: draft.subjectName,
      dayOfWeek: draft.dayOfWeek,
      startTime: draft.startTime,
      endTime: draft.endTime,
      type: LectureType.lecture, // Default to lecture
    );
  }

  /// Save all draft lectures
  Future<Map<String, int>> saveAllDraftLectures() async {
    int successCount = 0;
    int failureCount = 0;

    for (final draft in _draftLectures) {
      final success = await saveDraftLecture(draft);
      if (success) {
        successCount++;
      } else {
        failureCount++;
      }
    }

    return {
      'success': successCount,
      'failure': failureCount,
    };
  }

  /// Clear draft lectures
  void clearDrafts() {
    _draftLectures = [];
    _parsedText = null;
    _error = null;
    notifyListeners();
  }

  /// Remove a draft lecture
  void removeDraft(int index) {
    if (index >= 0 && index < _draftLectures.length) {
      _draftLectures.removeAt(index);
      notifyListeners();
    }
  }

  /// Update a draft lecture
  void updateDraft(int index, DraftLecture updatedDraft) {
    if (index >= 0 && index < _draftLectures.length) {
      // Replace list so UI and any cached references see the change
      _draftLectures = List<DraftLecture>.from(_draftLectures)
        ..[index] = updatedDraft;
      notifyListeners();
    }
  }

  /// Add a draft lecture
  void addDraft(DraftLecture draft) {
    _draftLectures.add(draft);
    notifyListeners();
  }

  /// Set draft lectures directly (used when coming from Gemini)
  void setDraftLectures(List<DraftLecture> drafts) {
    _draftLectures = List.from(drafts);
    notifyListeners();
  }
}

