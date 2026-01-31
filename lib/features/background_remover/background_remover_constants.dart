/// Shared constants for Background Remover feature.
/// Keeps hero tags, limits, and durations consistent across screens.
library;

/// Hero tag for the result image when transitioning Processing → Preview.
const String kBackgroundRemoverResultHeroTag = 'background_remover_result';

/// Hero tag for the main illustration (Home → Processing) for seamless transition.
const String kBackgroundRemoverHeroIllustrationTag = 'background_remover_illustration';

/// Max image file size (20 MB). Larger files show "Image too large" error.
const int kMaxImageSizeBytes = 20 * 1024 * 1024;

/// Standard animation durations (60fps-friendly: 16ms frames, no jank).
const Duration kAnimFast = Duration(milliseconds: 200);
const Duration kAnimMedium = Duration(milliseconds: 300);
const Duration kAnimSlow = Duration(milliseconds: 450);
/// Entrance animation for hero / screen enter (slightly longer for polish).
const Duration kAnimEnter = Duration(milliseconds: 600);
