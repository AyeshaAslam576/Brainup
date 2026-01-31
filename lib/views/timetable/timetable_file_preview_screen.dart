import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../core/theme/app_theme.dart';
import '../../models/timetable_file_model.dart';
import 'timetable_parse_review_screen.dart';
import 'ocr_processing_screen.dart';

class TimetableFilePreviewScreen extends StatelessWidget {
  final TimetableFileModel fileModel;

  const TimetableFilePreviewScreen({
    super.key,
    required this.fileModel,
  });

  @override
  Widget build(BuildContext context) {
    final isImage = fileModel.fileType == 'image';
    final isPdf = fileModel.fileType == 'pdf';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            AppHaptics.lightImpact();
            Navigator.of(context).pop();
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              CupertinoIcons.back,
              color: Colors.white,
            ),
          ),
        ),
        title: Text(
          fileModel.fileName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            isImage
                ? _buildImageView()
                : isPdf
                    ? _buildPdfView()
                    : const Center(
                        child: Text(
                          'Unsupported file type',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
            // Parse/Extract Text Button (Floating)
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: _buildParseButton(context, isImage || isPdf),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageView() {
    return Center(
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Image.file(
          File(fileModel.filePath),
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildPdfView() {
    // PDF preview - can be enhanced with a PDF viewer package later
    // For now, show file information
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: AppTheme.gradientPurple,
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: const Icon(
              CupertinoIcons.doc_text,
              size: 50,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'PDF File',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              fileModel.fileName,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            fileModel.formattedFileSize,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 32),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'PDF preview will be available after OCR processing is implemented.',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParseButton(BuildContext context, bool canParse) {
    if (!canParse) {
      return const SizedBox.shrink();
    }

    final isImage = fileModel.fileType == 'image';
    final isPdf = fileModel.fileType == 'pdf';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Main action button - direct AI scanning for images
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isPdf ? [Colors.grey, Colors.grey.shade600] : AppTheme.gradientBlue,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (isPdf ? Colors.grey : AppTheme.gradientBlue[0]).withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            onPressed: () {
              AppHaptics.mediumImpact();
              if (isImage) {
                // Direct AI scanning - no dialog needed
                _startAIScanning(context);
              } else if (isPdf) {
                // PDF scanning unavailable - show info
                _showPdfUnavailableDialog(context);
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isPdf ? CupertinoIcons.exclamationmark_circle : CupertinoIcons.sparkles,
                  color: Colors.white,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  isPdf ? 'PDF Scanning Unavailable' : 'Scan with AI',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
        
        // Secondary option - manual entry (subtle link)
        const SizedBox(height: 12),
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            AppHaptics.lightImpact();
            _showManualEntryDialog(context);
          },
          child: Text(
            'Or enter manually',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.7),
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );
  }

  void _startAIScanning(BuildContext context) {
    debugPrint('=== FILE PREVIEW: STARTING AI SCAN ===');
    debugPrint('File path: ${fileModel.filePath}');
    debugPrint('File type: ${fileModel.fileType}');
    debugPrint('File name: ${fileModel.fileName}');
    
    AppHaptics.selection();
    
    final file = File(fileModel.filePath);
    debugPrint('Created File object: ${file.path}');
    debugPrint('File exists: ${file.existsSync()}');
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) {
          debugPrint('Navigating to OcrProcessingScreen with file: ${file.path}');
          return OcrProcessingScreen(
            file: file,
          );
        },
      ),
    );
  }

  void _showPdfUnavailableDialog(BuildContext context) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('PDF Scanning'),
        content: const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(
            'PDF scanning is temporarily unavailable. Would you like to enter the timetable manually instead?',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.of(context).pop();
              _showManualEntryDialog(context);
            },
            child: const Text('Enter Manually'),
          ),
        ],
      ),
    );
  }

  void _showManualEntryDialog(BuildContext context) {
    final textController = TextEditingController();
    
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Enter Timetable Text'),
        content: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: SizedBox(
            height: 150,
            child: CupertinoTextField(
              controller: textController,
              placeholder: 'Paste timetable text here...\n\nExample:\nMonday 9:00 AM - 10:30 AM Mathematics\nTuesday 2:00 PM - 3:30 PM Physics',
              maxLines: 10,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final text = textController.text.trim();
              Navigator.of(context).pop();
              
              if (text.isNotEmpty) {
                AppHaptics.selection();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => TimetableParseReviewScreen(
                      ocrText: text,
                    ),
                  ),
                );
              }
            },
            child: const Text('Parse'),
          ),
        ],
      ),
    );
  }
}

