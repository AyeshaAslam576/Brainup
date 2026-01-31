import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../services/image_to_pdf_service.dart';

/// ViewModel for Image → PDF screen. Holds image list, progress, and
/// delegates PDF creation to [ImageToPdfService]. Unit-testable.
class ImageToPdfViewModel extends ChangeNotifier {
  ImageToPdfViewModel(this._service);

  final ImageToPdfService _service;

  final List<String> _imagePaths = [];
  bool _isGenerating = false;
  String? _error;
  String? _infoMessage;
  int _creationCurrent = 0;
  int _creationTotal = 0;
  Set<int> _staggerNewIndices = const {};

  List<String> get imagePaths => List.unmodifiable(_imagePaths);
  bool get isGenerating => _isGenerating;
  String? get error => _error;
  String? get infoMessage => _infoMessage;
  int get creationCurrent => _creationCurrent;
  int get creationTotal => _creationTotal;
  Set<int> get staggerNewIndices => _staggerNewIndices;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  void clearInfoMessage() {
    if (_infoMessage != null) {
      _infoMessage = null;
      notifyListeners();
    }
  }

  /// Adds [paths] to the list, skipping duplicates. New indices are
  /// marked for stagger animation. Returns number of skipped (duplicates).
  int addImages(List<String> paths) {
    if (paths.isEmpty) return 0;
    final existing = _imagePaths.toSet();
    final newPaths = paths.where((p) => File(p).existsSync() && !existing.contains(p)).toList();
    final skipped = paths.length - newPaths.length;
    final startIndex = _imagePaths.length;
    _imagePaths.addAll(newPaths);
    _error = null;
    _staggerNewIndices = {for (int i = startIndex; i < _imagePaths.length; i++) i};
    notifyListeners();
    return skipped;
  }

  /// Removes image at [index]. Returns (removedPath, indexForUndo) or null if invalid.
  ({String path, int index})? removeImage(int index) {
    if (index < 0 || index >= _imagePaths.length) return null;
    final path = _imagePaths[index];
    final undoIndex = index;
    _imagePaths.removeAt(index);
    notifyListeners();
    return (path: path, index: undoIndex);
  }

  /// Re-inserts [path] at [index] (e.g. after undo).
  void insertImageAt(int index, String path) {
    final clamped = index.clamp(0, _imagePaths.length);
    _imagePaths.insert(clamped, path);
    notifyListeners();
  }

  void clearAll() {
    if (_imagePaths.isEmpty) return;
    _imagePaths.clear();
    notifyListeners();
  }

  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= _imagePaths.length ||
        newIndex < 0 ||
        newIndex >= _imagePaths.length) {
      return;
    }
    final item = _imagePaths.removeAt(oldIndex);
    _imagePaths.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, item);
    notifyListeners();
  }

  /// Clears stagger animation indices after UI has animated (call after a short delay).
  void clearStaggerNewIndices() {
    if (_staggerNewIndices.isNotEmpty) {
      _staggerNewIndices = const {};
      notifyListeners();
    }
  }

  /// Picks multiple images (gallery on mobile, file picker on web/desktop) and adds them.
  /// Sets [error] or [infoMessage] on failure/skip.
  Future<void> pickImages() async {
    _error = null;
    notifyListeners();
    try {
      List<String> paths = [];
      if (kIsWeb) {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          allowMultiple: true,
          withData: false,
        );
        if (result == null || result.files.isEmpty) return;
        paths = result.paths
            .whereType<String>()
            .where((p) => File(p).existsSync())
            .toList();
      } else {
        final picker = ImagePicker();
        final xFiles = await picker.pickMultiImage(imageQuality: 90);
        if (xFiles.isEmpty) return;
        paths = xFiles
            .map((f) => f.path)
            .whereType<String>()
            .where((p) => p.isNotEmpty && File(p).existsSync())
            .toList();
      }
      if (paths.isEmpty) {
        _error = 'No valid images selected.';
        notifyListeners();
        return;
      }
      final skipped = addImages(paths);
      if (skipped > 0) {
        _infoMessage = skipped == 1
            ? '1 image already added'
            : '$skipped images already added';
        notifyListeners();
      }
    } catch (_) {
      _error = 'Could not open file picker.';
      notifyListeners();
    }
  }

  /// Captures a photo and adds it. Sets [error] or [infoMessage] on failure/skip.
  Future<void> takePhoto() async {
    _error = null;
    notifyListeners();
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );
      if (xFile == null) return;
      final path = xFile.path;
      if (path.isEmpty || !File(path).existsSync()) {
        _error = 'Photo not saved.';
        notifyListeners();
        return;
      }
      if (_imagePaths.contains(path)) {
        _infoMessage = 'Photo already in list';
        notifyListeners();
        return;
      }
      addImages([path]);
    } catch (_) {
      _error = 'Could not open camera.';
      notifyListeners();
    }
  }

  /// Creates PDF from current images. Caller should show options dialog first.
  /// Returns result on success, null on failure (and sets [error]).
  Future<ImageToPdfResult?> createPdf({
    required String? outputFileName,
    required ImageToPdfPageSize pageSize,
  }) async {
    if (_imagePaths.isEmpty) return null;
    _isGenerating = true;
    _error = null;
    _creationTotal = _imagePaths.length;
    _creationCurrent = 0;
    notifyListeners();
    try {
      final total = _imagePaths.length;
      // Progress only on main isolate; isolate path (large lists) has no per-page updates.
      final useProgress = total >= 10 && total < ImageToPdfService.isolateThreshold;
      final result = await _service.createPdfFromImages(
        List.from(_imagePaths),
        outputFileName: outputFileName,
        pageSize: pageSize,
        onProgress: useProgress
            ? (current, totalCount) {
                _creationCurrent = current;
                _creationTotal = totalCount;
                notifyListeners();
              }
            : null,
      );
      _isGenerating = false;
      notifyListeners();
      return result;
    } on ImageToPdfException catch (e) {
      _isGenerating = false;
      _error = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _isGenerating = false;
      _error = 'Failed to create PDF. Please try again.';
      notifyListeners();
      return null;
    }
  }
}
