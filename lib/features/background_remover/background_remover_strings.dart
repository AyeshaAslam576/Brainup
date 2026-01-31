/// User-facing strings for Background Remover feature.
/// Centralized for consistency and i18n readiness.
library;

class BackgroundRemoverStrings {
  // Home Screen
  static const String homeTitle = 'Background Remover';
  static const String homeSubtitle = 'Remove image backgrounds';
  static const String homeHeadline = 'Remove Background';
  static const String homeTagline = 'Offline & Online Smart Processing';
  static const String homePickImageButton = 'Pick Image';
  static const String homeOfflineHint = 'Works even without internet';
  static const String homeRecentLabel = 'Recent';
  static const String homePickSourceTitle = 'Pick image from';
  static const String homePickGallery = 'Gallery';
  static const String homePickCamera = 'Camera';
  
  // Mode badges
  static const String modeEnhanced = 'Enhanced Mode';
  static const String modeOffline = 'Offline Mode';
  
  // Processing Screen
  static const String processingTitle = 'Processing';
  static const String processingDone = 'Done';
  static const String processingViewResult = 'View result';
  static const String processingRetry = 'Retry';
  
  // Processing phase messages (based on progress)
  static const String processingPhaseAnalyzing = 'Analyzing image...';
  static const String processingPhaseDetecting = 'Detecting subject...';
  static const String processingPhaseRemoving = 'Removing background...';
  
  // Preview Screen
  static const String previewTitle = 'Preview';
  static const String previewUndo = 'Undo';
  static const String previewReset = 'Reset';
  static const String previewExport = 'Export';
  static const String previewExportTitle = 'Export';
  
  // Export options
  static const String exportSaveAsPng = 'Save as PNG';
  static const String exportSaveAsPngSubtitle = 'Transparent';
  static const String exportSaveAsJpg = 'Save as JPG';
  static const String exportSaveAsJpgSubtitle = 'White bg';
  static const String exportSaveToGallery = 'Save to gallery';
  static const String exportSaveToGallerySubtitle = 'Photos';
  static const String exportShare = 'Share';
  static const String exportShareSubtitle = 'Share sheet';
  
  // Export success messages
  static const String exportSuccessPng = 'Saved as PNG';
  static const String exportSuccessJpg = 'Saved as JPG';
  static const String exportSuccessGallery = 'Saved to gallery';
  static const String exportSuccessShared = 'Shared';
  
  // Error messages
  static const String errorImageTooLarge = 'Image is too large. Use an image under 20 MB.';
  static const String errorNoImageToExport = 'No image to export';
  static const String errorExportFailed = 'Export failed';
  
  // Date formatting
  static const String dateToday = 'Today';
  static const String dateYesterday = 'Yesterday';
  static const List<String> monthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
}
