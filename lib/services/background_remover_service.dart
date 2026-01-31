import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Result of background removal: image bytes and whether online API was used.
class BackgroundRemovalResult {
  const BackgroundRemovalResult({
    required this.bytes,
    required this.usedOnlineMode,
  });

  final Uint8List bytes;
  final bool usedOnlineMode;
}

/// Hybrid background removal: online API when network available,
/// offline placeholder otherwise. Structured for future ML/API plug-in.
class BackgroundRemoverService {
  BackgroundRemoverService();

  final Connectivity _connectivity = Connectivity();

  /// Returns true if network is available (wifi or mobile).
  Future<bool> hasNetwork() async {
    try {
      final result = await _connectivity.checkConnectivity();
      if (result.isEmpty) return false;
      if (result.contains(ConnectivityResult.none) &&
          result.length == 1) return false;
      return result.any((r) =>
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.ethernet);
    } catch (e) {
      if (kDebugMode) debugPrint('BackgroundRemoverService.hasNetwork: $e');
      return false;
    }
  }

  /// Removes background from [image]. Uses online API when network available,
  /// offline placeholder otherwise. Returns image bytes and mode used.
  /// Plug in real ML/API by replacing [_callOnlineRemoval] / [_callOfflineRemoval].
  Future<BackgroundRemovalResult> removeBackground(File image) async {
    if (!image.existsSync()) {
      throw BackgroundRemovalException('Image file not found');
    }

    final online = await hasNetwork();
    final Uint8List bytes = online
        ? await _callOnlineRemoval(image)
        : await _callOfflineRemoval(image);

    return BackgroundRemovalResult(
      bytes: bytes,
      usedOnlineMode: online,
    );
  }

  /// Convenience: returns only bytes (for callers that don't need mode).
  Future<Uint8List> removeBackgroundBytes(File image) async {
    final result = await removeBackground(image);
    return result.bytes;
  }

  /// Online path: call remote API. Replace with real API client later.
  Future<Uint8List> _callOnlineRemoval(File file) async {
    // Simulate API delay; replace with real HTTP call + response bytes.
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw BackgroundRemovalException('Empty image');
    // Mock: return same image (no real removal yet). Replace with API response.
    return Uint8List.fromList(bytes);
  }

  /// Offline path: local segmentation placeholder. Replace with real ML model later.
  Future<Uint8List> _callOfflineRemoval(File file) async {
    // Simulate local processing delay; replace with ML inference.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) throw BackgroundRemovalException('Empty image');
    // Placeholder: return same image. Plug in segmentation model here.
    return Uint8List.fromList(bytes);
  }
}

class BackgroundRemovalException implements Exception {
  BackgroundRemovalException(this.message);
  final String message;
  @override
  String toString() => 'BackgroundRemovalException: $message';
}
