import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import 'timetable_parse_review_screen.dart';

class OcrTextPreviewScreen extends StatefulWidget {
  final String extractedText;
  final String filePath;

  const OcrTextPreviewScreen({
    super.key,
    required this.extractedText,
    required this.filePath,
  });

  @override
  State<OcrTextPreviewScreen> createState() => _OcrTextPreviewScreenState();
}

class _OcrTextPreviewScreenState extends State<OcrTextPreviewScreen> {
  late TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.extractedText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _handleContinue() {
    final editedText = _textController.text.trim();
    
    if (editedText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter some text to continue'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    AppHaptics.selection();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TimetableParseReviewScreen(
          ocrText: editedText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
          'Review Extracted Text',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onPressed: _handleContinue,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppTheme.gradientBlue,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Instruction Card
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: GlassmorphismCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: AppTheme.gradientBlue,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          CupertinoIcons.info,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You can edit the extracted text before parsing. Make sure all timetable information is correct.',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.darkTextSecondary
                                : AppTheme.lightTextSecondary,
                            height: 1.4,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Editable Text Field
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassmorphismCard(
                    padding: EdgeInsets.zero,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.grey[900]?.withValues(alpha: 0.3)
                            : Colors.grey[50]?.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: TextField(
                          controller: _textController,
                          maxLines: null,
                          expands: true,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.darkTextPrimary
                                : AppTheme.lightTextPrimary,
                            height: 1.8, // Increased line height
                            letterSpacing: 0.3,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'No text extracted...',
                            hintStyle: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 16,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? AppTheme.darkTextTertiary
                                  : AppTheme.lightTextTertiary,
                              height: 1.8,
                            ),
                            contentPadding: const EdgeInsets.all(0),
                          ),
                          textAlignVertical: TextAlignVertical.top,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

