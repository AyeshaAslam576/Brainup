import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'package:braintask/services/background_remover_service.dart';
import 'package:braintask/services/background_remover_export_service.dart';
import '../background_remover_constants.dart';
import '../data/recent_background_image.dart';
import '../data/recent_background_image_repository.dart';

/// ViewModel for Background Remover feature.
/// Uses [BackgroundRemoverService] for hybrid online/offline removal
/// and [BackgroundRemoverExportService] for export.
class BackgroundRemoverViewModel extends ChangeNotifier {
  BackgroundRemoverViewModel(this._repo, this._service, this._exportService);

  final RecentBackgroundImageRepository _repo;
  final BackgroundRemoverService _service;
  final BackgroundRemoverExportService _exportService;
  final ImagePicker _picker = ImagePicker();

  String? _selectedImagePath;
  bool _isProcessing = false;
  double _processingProgress = 0.0;
  String? _resultImagePath;
  String? _error;
  List<RecentBackgroundImage> _recentImages = [];
  bool _recentsLoaded = false;
  bool _isEnhancedMode = true;
  Timer? _progressTimer;

  String? get selectedImagePath => _selectedImagePath;
  bool get isProcessing => _isProcessing;
  double get processingProgress => _processingProgress;
  String? get resultImagePath => _resultImagePath;
  String? get error => _error;
  List<RecentBackgroundImage> get recentImages => List.unmodifiable(_recentImages);
  bool get recentsLoaded => _recentsLoaded;
  /// True when network is available (Enhanced Mode); false = Offline Mode.
  bool get isEnhancedMode => _isEnhancedMode;

  bool get hasSelectedImage =>
      _selectedImagePath != null && _selectedImagePath!.isNotEmpty;
  bool get hasResult =>
      _resultImagePath != null && _resultImagePath!.isNotEmpty;

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  /// Refresh connectivity and update [isEnhancedMode]. Call when screen is shown.
  Future<void> refreshConnectivity() async {
    final online = await _service.hasNetwork();
    if (_isEnhancedMode != online) {
      _isEnhancedMode = online;
      notifyListeners();
    }
  }

  /// Load recent images and refresh connectivity.
  Future<void> loadRecents() async {
    _recentImages = await _repo.getRecents();
    _recentsLoaded = true;
    await refreshConnectivity();
    notifyListeners();
  }

  Future<String?> pickFromGallery() async {
    _error = null;
    notifyListeners();
    final xFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (xFile == null) return null;
    await _repo.addRecent(xFile.path);
    _selectedImagePath = xFile.path;
    _resultImagePath = null;
    await loadRecents();
    return xFile.path;
  }

  Future<String?> pickFromCamera() async {
    _error = null;
    notifyListeners();
    final xFile = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    if (xFile == null) return null;
    await _repo.addRecent(xFile.path);
    _selectedImagePath = xFile.path;
    _resultImagePath = null;
    await loadRecents();
    return xFile.path;
  }

  void selectRecent(String path) {
    if (path.isEmpty) return;
    _selectedImagePath = path;
    _error = null;
    _resultImagePath = null;
    notifyListeners();
  }

  void setSelectedImage(String? path) {
    if (_selectedImagePath != path) {
      _selectedImagePath = path;
      _error = null;
      _resultImagePath = null;
      notifyListeners();
    }
  }

  /// Start background removal via [BackgroundRemoverService]. Validates file exists
  /// and size ≤ [kMaxImageSizeBytes]; progress is simulated while async runs.
  Future<void> startProcessing() async {
    if (_selectedImagePath == null) return;
    final file = File(_selectedImagePath!);
    if (!file.existsSync()) {
      _error = 'Image file not found';
      notifyListeners();
      return;
    }
    final length = await file.length();
    if (length > kMaxImageSizeBytes) {
      _error = 'Image is too large. Use an image under 20 MB.';
      notifyListeners();
      return;
    }

    _isProcessing = true;
    _processingProgress = 0.0;
    _error = null;
    _resultImagePath = null;
    notifyListeners();

    _progressTimer?.cancel();
    _progressTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!_isProcessing) return;
      if (_processingProgress >= 0.9) return;
      _processingProgress = (_processingProgress + 0.1).clamp(0.0, 0.9);
      notifyListeners();
    });

    try {
      final result = await _service.removeBackground(file);
      _progressTimer?.cancel();
      _progressTimer = null;
      _processingProgress = 1.0;

      final dir = await getTemporaryDirectory();
      final name = 'bg_removed_${DateTime.now().millisecondsSinceEpoch}.png';
      final outPath = p.join(dir.path, name);
      final outFile = File(outPath);
      await outFile.writeAsBytes(result.bytes);

      _isProcessing = false;
      _resultImagePath = outPath;
      notifyListeners();
    } on BackgroundRemovalException catch (e) {
      _progressTimer?.cancel();
      _progressTimer = null;
      _isProcessing = false;
      _error = e.message;
      notifyListeners();
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('BackgroundRemoverViewModel.startProcessing: $e\n$st');
      }
      _progressTimer?.cancel();
      _progressTimer = null;
      _isProcessing = false;
      _error = 'Something went wrong';
      notifyListeners();
    }
  }

  void cancelProcessing() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _isProcessing = false;
    notifyListeners();
  }

  /// Save result as PNG (transparent). Returns [ExportResult].
  Future<ExportResult> exportSaveAsPng() async {
    if (_resultImagePath == null) return ExportResult.fail('No image to export');
    return _exportService.saveAsPng(_resultImagePath!);
  }

  /// Save result as JPG (white background). Returns [ExportResult].
  Future<ExportResult> exportSaveAsJpg() async {
    if (_resultImagePath == null) return ExportResult.fail('No image to export');
    return _exportService.saveAsJpg(_resultImagePath!);
  }

  /// Save result to device gallery. Requests permission; returns [ExportResult].
  Future<ExportResult> exportToGallery() async {
    if (_resultImagePath == null) return ExportResult.fail('No image to export');
    return _exportService.saveToGallery(_resultImagePath!, asJpg: false);
  }

  /// Share result via system share sheet. Returns [ExportResult].
  Future<ExportResult> exportShare() async {
    if (_resultImagePath == null) return ExportResult.fail('No image to export');
    return _exportService.share(_resultImagePath!);
  }

  void reset() {
    _selectedImagePath = null;
    _isProcessing = false;
    _processingProgress = 0.0;
    _resultImagePath = null;
    _error = null;
    _progressTimer?.cancel();
    _progressTimer = null;
    notifyListeners();
  }
}
