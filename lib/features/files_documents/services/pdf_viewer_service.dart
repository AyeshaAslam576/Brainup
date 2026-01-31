import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pdf_document_model.dart';

const String _lastPagePrefix = 'pdf_last_page_';
const String _logTag = 'PdfViewer';

/// Service for PDF viewer operations.
/// Offline-first: load and validate PDF files locally.
/// Actual rendering is done by Syncfusion SfPdfViewer; this service provides metadata.
///
/// Memory: We only read file metadata (path, size) here. The full PDF is never loaded
/// into memory by this service; SfPdfViewer.file() streams from disk, which keeps
/// memory usage lower for large PDFs.
class PdfViewerService {
  PdfViewerService();

  static String _keyForPath(String path) => '$_lastPagePrefix${path.hashCode.abs()}';

  Future<int?> getLastOpenedPage(String filePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final page = prefs.getInt(_keyForPath(filePath));
      return page;
    } catch (_) {
      return null;
    }
  }

  Future<void> setLastOpenedPage(String filePath, int page) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyForPath(filePath), page);
    } catch (_) {}
  }

  /// Load and validate a PDF file for viewing.
  /// Returns metadata only; page count is set later in the viewer.
  /// We do not read PDF contents here so large files don't bloat memory.
  Future<PdfDocumentModel?> loadDocument(File file) async {
    if (!file.existsSync()) {
      if (kDebugMode) debugPrint('[$_logTag] loadDocument: file not found');
      return null;
    }
    final path = file.path;
    final bytes = await file.length();
    if (kDebugMode) {
      debugPrint('[$_logTag] loadDocument: path=$path size=${bytes ~/ 1024}KB');
    }
    final name = p.basename(path);
    final id = path.hashCode.abs().toString();
    return PdfDocumentModel(
      id: id,
      filePath: path,
      displayName: name,
      pageCount: null,
      lastOpenedPage: null,
      fileSizeBytes: bytes,
      lastOpenedAt: DateTime.now(),
    );
  }

  /// No native resources to dispose here; Syncfusion controller is disposed by the screen.
  /// Exists so ViewModel can coordinate cleanup (e.g. future cache release).
  Future<void> disposeDocument() async {
    if (kDebugMode) debugPrint('[$_logTag] disposeDocument');
  }
}
