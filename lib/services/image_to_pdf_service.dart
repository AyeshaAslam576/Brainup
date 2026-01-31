import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Result of PDF creation: path and optional counts for skipped (missing) files.
class ImageToPdfResult {
  const ImageToPdfResult({
    required this.path,
    required this.pagesAdded,
    this.skippedNotFound = 0,
  });

  final String path;
  final int pagesAdded;
  final int skippedNotFound;
}

/// Page size for PDF output.
enum ImageToPdfPageSize {
  a4,
  letter,
}

/// Sendable payload for isolate: paths + page size. No progress callback.
class _IsolatePdfPayload {
  const _IsolatePdfPayload(this.imagePaths, this.pageSize);
  final List<String> imagePaths;
  final ImageToPdfPageSize pageSize;
}

/// Sendable result from isolate: PDF bytes + counts. Main isolate writes file.
class _IsolatePdfResult {
  const _IsolatePdfResult(this.bytes, this.pagesAdded, this.skippedNotFound);
  final List<int> bytes;
  final int pagesAdded;
  final int skippedNotFound;
}

/// Static entry for [compute]. Builds PDF in isolate; returns bytes + counts.
/// Throws [ImageToPdfException] on failure. Does not touch path_provider.
Future<_IsolatePdfResult> _buildPdfInIsolate(_IsolatePdfPayload payload) async {
  const maxImages = 100;
  const maxFileSizeBytes = 25 * 1024 * 1024; // 25 MB per image

  final imagePaths = payload.imagePaths;
  if (imagePaths.isEmpty) {
    throw ImageToPdfException('No images selected');
  }
  if (imagePaths.length > maxImages) {
    throw ImageToPdfException(
      'Too many images (max $maxImages). You have ${imagePaths.length}.',
    );
  }

  PdfPageFormat pageFormat;
  switch (payload.pageSize) {
    case ImageToPdfPageSize.a4:
      pageFormat = PdfPageFormat.a4;
      break;
    case ImageToPdfPageSize.letter:
      pageFormat = PdfPageFormat.letter;
      break;
  }

  final pdf = pw.Document();
  int pagesAdded = 0;
  int skippedNotFound = 0;

  for (int i = 0; i < imagePaths.length; i++) {
    final path = imagePaths[i];
    final file = File(path);
    if (!file.existsSync()) {
      skippedNotFound++;
      continue;
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxFileSizeBytes) {
      throw ImageToPdfException(
        'Image too large: ${p.basename(path)} (max 25 MB)',
      );
    }

    try {
      final image = pw.MemoryImage(bytes);
      pdf.addPage(
        pw.Page(
          pageFormat: pageFormat,
          build: (pw.Context context) {
            return pw.Container(
              width: pageFormat.width,
              height: pageFormat.height,
              child: pw.Center(
                child: pw.Image(image, fit: pw.BoxFit.contain),
              ),
            );
          },
        ),
      );
      pagesAdded++;
    } catch (e) {
      throw ImageToPdfException(
        'Invalid or unsupported image: ${p.basename(path)}. Use JPG or PNG.',
      );
    }
  }

  if (pagesAdded == 0) {
    throw ImageToPdfException(
      skippedNotFound > 0
          ? 'No images found. $skippedNotFound file${skippedNotFound == 1 ? '' : 's'} no longer exist.'
          : 'No valid images to add.',
    );
  }

  final pdfBytes = await pdf.save();
  return _IsolatePdfResult(pdfBytes, pagesAdded, skippedNotFound);
}

/// Offline-first service: creates a PDF from a list of image file paths.
/// Each image becomes one page (image scaled to fit). Returns path to saved PDF.
/// For large lists (>= [isolateThreshold]) PDF is built in an isolate to avoid UI jank.
class ImageToPdfService {
  ImageToPdfService();

  static const int _maxImages = 100;
  static const int _maxFileSizeBytes = 25 * 1024 * 1024; // 25 MB per image

  /// When [imagePaths].length >= this, PDF is built in an isolate (no per-page progress).
  static const int isolateThreshold = 20;

  static PdfPageFormat _pageFormatFrom(ImageToPdfPageSize size) {
    switch (size) {
      case ImageToPdfPageSize.a4:
        return PdfPageFormat.a4;
      case ImageToPdfPageSize.letter:
        return PdfPageFormat.letter;
    }
  }

  /// Creates a PDF from [imagePaths] (order preserved) and saves to app storage.
  /// Missing files are skipped; result reports [pagesAdded] and [skippedNotFound].
  /// For [imagePaths].length >= [isolateThreshold], work runs in an isolate (no [onProgress]).
  /// [outputFileName] optional base name without extension (e.g. "Report_Jan");
  ///   if null, uses "images_YYYYMMDD_HHmm".
  /// [pageSize] defaults to A4.
  /// [onProgress] optional callback (current, total) for 10+ images; only used on main isolate.
  /// Returns [ImageToPdfResult] with path and counts.
  /// Throws [ImageToPdfException] only if no images could be added (all missing or invalid).
  Future<ImageToPdfResult> createPdfFromImages(
    List<String> imagePaths, {
    String? outputFileName,
    ImageToPdfPageSize pageSize = ImageToPdfPageSize.a4,
    void Function(int current, int total)? onProgress,
  }) async {
    if (imagePaths.isEmpty) {
      throw ImageToPdfException('No images selected');
    }
    if (imagePaths.length > _maxImages) {
      throw ImageToPdfException(
        'Too many images (max $_maxImages). You have ${imagePaths.length}.',
      );
    }

    if (imagePaths.length >= isolateThreshold) {
      return _createPdfFromImagesInIsolate(
        imagePaths,
        outputFileName: outputFileName,
        pageSize: pageSize,
      );
    }

    return _createPdfFromImagesOnMainIsolate(
      imagePaths,
      outputFileName: outputFileName,
      pageSize: pageSize,
      onProgress: onProgress,
    );
  }

  /// Builds PDF in an isolate; main isolate writes file. No progress callback.
  Future<ImageToPdfResult> _createPdfFromImagesInIsolate(
    List<String> imagePaths, {
    String? outputFileName,
    required ImageToPdfPageSize pageSize,
  }) async {
    final payload = _IsolatePdfPayload(List.from(imagePaths), pageSize);
    final result = await compute(_buildPdfInIsolate, payload);

    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(dir.path, 'image_to_pdf'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }

    final baseName = _outputBaseName(outputFileName);
    final outputPath = p.join(pdfDir.path, baseName);
    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(result.bytes);

    return ImageToPdfResult(
      path: outputPath,
      pagesAdded: result.pagesAdded,
      skippedNotFound: result.skippedNotFound,
    );
  }

  /// Builds PDF on main isolate with optional [onProgress].
  Future<ImageToPdfResult> _createPdfFromImagesOnMainIsolate(
    List<String> imagePaths, {
    String? outputFileName,
    required ImageToPdfPageSize pageSize,
    void Function(int current, int total)? onProgress,
  }) async {
    final pdf = pw.Document();
    final pageFormat = _pageFormatFrom(pageSize);
    int pagesAdded = 0;
    int skippedNotFound = 0;

    for (int i = 0; i < imagePaths.length; i++) {
      final path = imagePaths[i];
      final file = File(path);
      if (!file.existsSync()) {
        skippedNotFound++;
        continue;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxFileSizeBytes) {
        throw ImageToPdfException(
          'Image too large: ${p.basename(path)} (max 25 MB)',
        );
      }

      try {
        final image = pw.MemoryImage(bytes);
        pdf.addPage(
          pw.Page(
            pageFormat: pageFormat,
            build: (pw.Context context) {
              return pw.Container(
                width: pageFormat.width,
                height: pageFormat.height,
                child: pw.Center(
                  child: pw.Image(image, fit: pw.BoxFit.contain),
                ),
              );
            },
          ),
        );
        pagesAdded++;
        onProgress?.call(pagesAdded, imagePaths.length - skippedNotFound);
      } catch (e) {
        throw ImageToPdfException(
          'Invalid or unsupported image: ${p.basename(path)}. Use JPG or PNG.',
        );
      }
    }

    if (pagesAdded == 0) {
      throw ImageToPdfException(
        skippedNotFound > 0
            ? 'No images found. $skippedNotFound file${skippedNotFound == 1 ? '' : 's'} no longer exist.'
            : 'No valid images to add.',
      );
    }

    final dir = await getApplicationDocumentsDirectory();
    final pdfDir = Directory(p.join(dir.path, 'image_to_pdf'));
    if (!await pdfDir.exists()) {
      await pdfDir.create(recursive: true);
    }

    final baseName = _outputBaseName(outputFileName);
    final outputPath = p.join(pdfDir.path, baseName);
    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(await pdf.save());

    return ImageToPdfResult(
      path: outputPath,
      pagesAdded: pagesAdded,
      skippedNotFound: skippedNotFound,
    );
  }

  static String _outputBaseName(String? outputFileName) {
    if (outputFileName != null && outputFileName.trim().isNotEmpty) {
      var baseName = outputFileName.trim().replaceAll(RegExp(r'[^\w\-.]'), '_');
      if (baseName.isEmpty) baseName = 'document';
      if (!baseName.endsWith('.pdf')) baseName = '$baseName.pdf';
      return baseName;
    }
    final now = DateTime.now();
    return 'images_${now.year}${now.month.toString().padLeft(2, '0')}${now.day}'
        '_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}.pdf';
  }
}

/// Thrown when PDF creation fails.
class ImageToPdfException implements Exception {
  ImageToPdfException(this.message);
  final String message;
  @override
  String toString() => message;
}
