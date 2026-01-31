import 'package:flutter/services.dart';

/// Haptic feedback helper for premium feel
class AppHaptics {
  /// Light impact feedback (for button taps)
  static void lightImpact() {
    HapticFeedback.lightImpact();
  }

  /// Medium impact feedback (for card selections)
  static void mediumImpact() {
    HapticFeedback.mediumImpact();
  }

  /// Heavy impact feedback (for important actions)
  static void heavyImpact() {
    HapticFeedback.heavyImpact();
  }

  /// Selection feedback (for toggles, switches)
  static void selection() {
    HapticFeedback.selectionClick();
  }
}






