import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../models/pdf_document_model.dart';
import '../../services/pdf_viewer_service.dart';

/// ViewModel for the PDF Viewer screen.
/// Holds document state, current page, zoom; coordinates with [PdfViewerService]
/// and [PdfViewerController] for navigation/zoom. Logic stays here; UI only binds.
class PdfViewerViewModel extends ChangeNotifier {
  PdfViewerViewModel(this._pdfViewerService);

  final PdfViewerService _pdfViewerService;

  static const String _logTag = 'PdfViewer';

  PdfDocumentModel? _currentDocument;
  int _currentPage = 1;
  int _initialPageNumber = 1;
  double _zoomLevel = 1.0;
  bool _isLoading = false;
  String? _error;
  bool _disposed = false;

  /// Incremented on each openFile; used to ignore completions from a previous open
  /// (e.g. user opens A, then quickly opens B — we must not apply A's result).
  int _openId = 0;

  PdfViewerController? _controller;

  PdfDocumentModel? get currentDocument => _currentDocument;
  int get currentPage => _currentPage;
  int get initialPageNumber => _initialPageNumber;
  int get pageCount => _currentDocument?.pageCount ?? 0;
  double get zoomLevel => _zoomLevel;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Attach the Syncfusion controller so ViewModel can drive navigation/zoom.
  /// Call from the screen when building SfPdfViewer; clear on close.
  void attachController(PdfViewerController? controller) {
    _controller = controller;
    _notifySafe();
  }

  /// Open a PDF file. Loads metadata via service; actual PDF is rendered by SfPdfViewer.
  /// Uses _openId so that if the user opens another file before this completes,
  /// we ignore this result and avoid overwriting state (prevents crashes on fast navigation).
  Future<void> openFile(File file) async {
    _disposed = false;
    _openId += 1;
    final thisOpenId = _openId;
    _isLoading = true;
    _error = null;
    _currentDocument = null;
    _currentPage = 1;
    _initialPageNumber = 1;
    _zoomLevel = 1.0;
    _notifySafe();
    if (kDebugMode) debugPrint('[$_logTag] openFile start id=$thisOpenId path=${file.path}');

    try {
      final doc = await _pdfViewerService.loadDocument(file);
      // Ignore result if user already opened another file or closed the viewer.
      if (thisOpenId != _openId || _disposed) {
        if (kDebugMode) debugPrint('[$_logTag] openFile ignored (stale or disposed) id=$thisOpenId');
        return;
      }
      if (doc != null) {
        _currentDocument = doc;
        final lastPage = await _pdfViewerService.getLastOpenedPage(doc.filePath);
        _initialPageNumber = (lastPage != null && lastPage >= 1) ? lastPage : 1;
        _currentPage = _initialPageNumber;
        _error = null;
        if (kDebugMode) debugPrint('[$_logTag] openFile done id=$thisOpenId initialPage=$_initialPageNumber');
      } else {
        _error = 'File not found or not readable';
        if (kDebugMode) debugPrint('[$_logTag] openFile failed: file not found');
      }
    } catch (e) {
      if (thisOpenId == _openId && !_disposed) {
        _error = 'Failed to load PDF: $e';
        if (kDebugMode) debugPrint('[$_logTag] openFile error: $e');
      }
    } finally {
      if (thisOpenId == _openId) {
        _isLoading = false;
        _notifySafe();
      }
    }
  }

  /// Only notifyListeners if not disposed; avoids calling into widgets after dispose.
  void _notifySafe() {
    if (!_disposed) notifyListeners();
  }

  Future<void> openFilePath(String path) async {
    await openFile(File(path));
  }

  /// Called when Syncfusion has loaded the document (provides page count).
  /// Guard: ignore if document was cleared (e.g. closeDocument during load) to prevent crashes.
  void onDocumentLoaded(int pageCount) {
    if (_currentDocument == null || _disposed) return;
    _currentDocument = _currentDocument!.copyWith(pageCount: pageCount);
    if (_initialPageNumber > pageCount) {
      _initialPageNumber = pageCount;
      _currentPage = pageCount;
      if (_controller != null) _controller!.jumpToPage(pageCount);
    }
    _notifySafe();
  }

  /// Called when the user scrolls to a new page (Syncfusion uses 1-based page number).
  /// Guard: ignore if document cleared so callbacks after dispose don't update state.
  void onPageChanged(int pageNumber) {
    if (_currentDocument == null || _disposed) return;
    _currentPage = pageNumber;
    final path = _currentDocument!.filePath;
    _pdfViewerService.setLastOpenedPage(path, pageNumber);
    _notifySafe();
  }

  /// Called when zoom level changes (e.g. pinch).
  void onZoomLevelChanged(double level) {
    if (_disposed) return;
    _zoomLevel = level;
    _notifySafe();
  }

  /// Navigate to a specific page (1-based). No-op if controller detached to avoid crashes.
  void jumpToPage(int page) {
    if (_controller == null || _disposed) return;
    final count = pageCount;
    if (count <= 0) return;
    final clamped = page.clamp(1, count);
    _currentPage = clamped;
    _controller!.jumpToPage(clamped);
    _notifySafe();
  }

  void nextPage() {
    if (pageCount <= 0 || _controller == null || _disposed) return;
    _controller!.nextPage();
  }

  void previousPage() {
    if (pageCount <= 0 || _controller == null || _disposed) return;
    _controller!.previousPage();
  }

  /// Set zoom level (e.g. from toolbar). No-op if controller detached.
  void setZoomLevel(double level) {
    if (_controller == null || _disposed) return;
    final clamped = level.clamp(0.5, 3.0);
    _zoomLevel = clamped;
    _controller!.zoomLevel = clamped;
    _notifySafe();
  }

  void zoomIn() {
    setZoomLevel(_zoomLevel + 0.25);
  }

  void zoomOut() {
    setZoomLevel(_zoomLevel - 0.25);
  }

  /// Clear current document and detach controller. Call on back/dispose.
  /// Important: null _controller first so any in-flight Syncfusion callbacks
  /// (onPageChanged, etc.) become no-ops and we don't call into a disposed controller.
  /// Then clear document/state so async openFile completions are ignored (_openId still applies).
  Future<void> closeDocument() async {
    if (kDebugMode) debugPrint('[$_logTag] closeDocument');
    _disposed = true;
    _controller = null;
    _currentDocument = null;
    _currentPage = 1;
    _initialPageNumber = 1;
    _zoomLevel = 1.0;
    _error = null;
    await _pdfViewerService.disposeDocument();
  }

  void clearError() {
    _error = null;
    _notifySafe();
  }

  /// Set error from UI callbacks (e.g. onDocumentLoadFailed). Guard so we don't update after dispose.
  void setError(String message) {
    if (_disposed) return;
    _error = message;
    if (kDebugMode) debugPrint('[$_logTag] setError: $message');
    _notifySafe();
  }
}
