import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../data/pdf_document_model.dart';
import '../data/recent_pdf_repository.dart';

/// ViewModel for the PDF reader screen. Holds document state, page, zoom;
/// coordinates with [RecentPdfRepository] and [PdfViewerController].
class PdfReaderViewModel extends ChangeNotifier {
  PdfReaderViewModel(this._repository);

  final RecentPdfRepository _repository;

  static const String _logTag = 'PdfReader';

  PdfDocumentModel? _currentDocument;
  int _currentPage = 1;
  int _initialPageNumber = 1;
  double _zoomLevel = 1.0;
  bool _isLoading = false;
  String? _error;
  bool _disposed = false;
  int _openId = 0;
  PdfViewerController? _controller;

  PdfDocumentModel? get currentDocument => _currentDocument;
  int get currentPage => _currentPage;
  int get initialPageNumber => _initialPageNumber;
  int get pageCount => _currentDocument?.pageCount ?? 0;
  double get zoomLevel => _zoomLevel;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void attachController(PdfViewerController? controller) {
    _controller = controller;
    _notifySafe();
  }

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
      final doc = await _repository.getDocumentMetadata(file);
      if (thisOpenId != _openId || _disposed) {
        if (kDebugMode) debugPrint('[$_logTag] openFile ignored (stale or disposed) id=$thisOpenId');
        return;
      }
      if (doc != null) {
        _currentDocument = doc;
        final lastPage = await _repository.getLastOpenedPage(doc.filePath);
        _initialPageNumber = (lastPage != null && lastPage >= 1) ? lastPage : 1;
        _currentPage = _initialPageNumber;
        _error = null;
        await _repository.addOrUpdateRecent(
          doc.filePath,
          doc.displayName,
          _initialPageNumber,
        );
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

  void _notifySafe() {
    if (!_disposed) notifyListeners();
  }

  Future<void> openFilePath(String path) async {
    await openFile(File(path));
  }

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

  void onPageChanged(int pageNumber) {
    if (_currentDocument == null || _disposed) return;
    _currentPage = pageNumber;
    _repository.setLastOpenedPage(_currentDocument!.filePath, pageNumber);
    _repository.updateLastPageInRecent(_currentDocument!.filePath, pageNumber);
    _notifySafe();
  }

  void onZoomLevelChanged(double level) {
    if (_disposed) return;
    _zoomLevel = level;
    _notifySafe();
  }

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

  void setZoomLevel(double level) {
    if (_controller == null || _disposed) return;
    final clamped = level.clamp(0.5, 3.0);
    _zoomLevel = clamped;
    _controller!.zoomLevel = clamped;
    _notifySafe();
  }

  void zoomIn() => setZoomLevel(_zoomLevel + 0.25);
  void zoomOut() => setZoomLevel(_zoomLevel - 0.25);

  Future<void> closeDocument() async {
    if (kDebugMode) debugPrint('[$_logTag] closeDocument');
    _disposed = true;
    _controller = null;
    _currentDocument = null;
    _currentPage = 1;
    _initialPageNumber = 1;
    _zoomLevel = 1.0;
    _error = null;
  }

  void clearError() {
    _error = null;
    _notifySafe();
  }

  void setError(String message) {
    if (_disposed) return;
    _error = message;
    if (kDebugMode) debugPrint('[$_logTag] setError: $message');
    _notifySafe();
  }
}
