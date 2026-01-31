import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

/// Result of an export operation.
class ExportResult {
  const ExportResult({
    required this.success,
    this.path,
    this.message,
  });

  final bool success;
  final String? path;
  final String? message;

  static ExportResult ok(String path) =>
      ExportResult(success: true, path: path);
  static ExportResult fail(String message) =>
      ExportResult(success: false, message: message);
}

/// Handles export: save as PNG/JPG, save to gallery, share.
/// Preserves quality (PNG lossless; JPG quality 95).
class BackgroundRemoverExportService {
  static const String _exportsDirName = 'BackgroundRemoverExports';
  static const int _jpgQuality = 95;

  /// Save result as PNG (keeps transparency) to app exports folder.
  /// Returns path of saved file.
  Future<ExportResult> saveAsPng(String sourcePath) async {
    try {
      final file = File(sourcePath);
      if (!file.existsSync()) return ExportResult.fail('Image not found');
      final dir = await _exportsDirectory();
      final name = 'bg_removed_${DateTime.now().millisecondsSinceEpoch}.png';
      final destPath = p.join(dir.path, name);
      await file.copy(destPath);
      return ExportResult.ok(destPath);
    } catch (e, st) {
      if (kDebugMode) debugPrint('saveAsPng: $e\n$st');
      return ExportResult.fail('Could not save PNG');
    }
  }

  /// Save result as JPG with white background (composites onto white, encodes at [_jpgQuality]).
  Future<ExportResult> saveAsJpg(String sourcePath) async {
    try {
      final file = File(sourcePath);
      if (!file.existsSync()) return ExportResult.fail('Image not found');
      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return ExportResult.fail('Could not decode image');

      final width = decoded.width;
      final height = decoded.height;
      final whiteBg = img.Image(width: width, height: height);
      img.fill(whiteBg, color: img.ColorRgba8(255, 255, 255, 255));
      img.compositeImage(whiteBg, decoded, dstX: 0, dstY: 0);

      final jpgBytes = img.encodeJpg(whiteBg, quality: _jpgQuality);

      final dir = await _exportsDirectory();
      final name = 'bg_removed_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final destPath = p.join(dir.path, name);
      await File(destPath).writeAsBytes(jpgBytes);
      return ExportResult.ok(destPath);
    } catch (e, st) {
      if (kDebugMode) debugPrint('saveAsJpg: $e\n$st');
      return ExportResult.fail('Could not save JPG');
    }
  }

  /// Save image to device gallery. Requests permission first; returns failure if denied.
  Future<ExportResult> saveToGallery(String sourcePath, {bool asJpg = false}) async {
    try {
      final granted = await _requestGalleryPermission();
      if (!granted) {
        return ExportResult.fail(
          'Permission needed to save to gallery. Enable in Settings.',
        );
      }

      if (asJpg) {
        final jpgResult = await saveAsJpg(sourcePath);
        if (!jpgResult.success || jpgResult.path == null) return jpgResult;
        final path = jpgResult.path!;
        final result = await ImageGallerySaver.saveFile(path);
        return _galleryResultFromMap(result, path);
      }

      final file = File(sourcePath);
      if (!file.existsSync()) return ExportResult.fail('Image not found');
      final bytes = await file.readAsBytes();
      final result = await ImageGallerySaver.saveImage(
        Uint8List.fromList(bytes),
        quality: 100,
        name: 'bg_removed_${DateTime.now().millisecondsSinceEpoch}',
      );
      return _galleryResultFromMap(result, sourcePath);
    } catch (e, st) {
      if (kDebugMode) debugPrint('saveToGallery: $e\n$st');
      return ExportResult.fail('Could not save to gallery');
    }
  }

  ExportResult _galleryResultFromMap(dynamic result, String fallbackPath) {
    if (result == null) return ExportResult.fail('Failed to save to gallery');
    if (result is Map && result['isSuccess'] == true) {
      final path = result['filePath'] as String? ?? result['file'] as String? ?? fallbackPath;
      return ExportResult.ok(path);
    }
    return ExportResult.fail(
      (result is Map && result['errorMessage'] != null)
          ? result['errorMessage'].toString()
          : (result is Map && result['error'] != null)
              ? result['error'].toString()
              : 'Failed to save to gallery',
    );
  }

  Future<bool> _requestGalleryPermission() async {
    final status = await Permission.photos.status;
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied) return false;
    final newStatus = await Permission.photos.request();
    return newStatus.isGranted;
  }

  /// Open system share sheet for the image.
  Future<ExportResult> share(String sourcePath) async {
    try {
      final file = File(sourcePath);
      if (!file.existsSync()) return ExportResult.fail('Image not found');
      await Share.shareXFiles([XFile(sourcePath)]);
      return ExportResult.ok(sourcePath);
    } catch (e, st) {
      if (kDebugMode) debugPrint('share: $e\n$st');
      return ExportResult.fail('Could not share');
    }
  }

  Future<Directory> _exportsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, _exportsDirName));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}
