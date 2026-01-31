import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../services/gemini_timetable_service.dart';
import 'timetable_preview_screen.dart';

class OcrProcessingScreen extends StatefulWidget {
  final File file;

  const OcrProcessingScreen({
    super.key,
    required this.file,
  });

  @override
  State<OcrProcessingScreen> createState() => _OcrProcessingScreenState();
}

class _OcrProcessingScreenState extends State<OcrProcessingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _rotationAnimation;

  bool _isProcessing = true;
  String? _error;
  GeminiTimetableService? _geminiService;

  @override
  void initState() {
    super.initState();

    // Setup animations
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );

    _rotationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.linear,
      ),
    );

    // Start Gemini processing
    _processGemini();
  }

  Future<void> _processGemini() async {
    debugPrint('=== OCR PROCESSING SCREEN: START ===');
    debugPrint('File path: ${widget.file.path}');
    debugPrint('File exists: ${await widget.file.exists()}');
    
    try {
      // Check network connectivity first
      debugPrint('=== CHECKING NETWORK CONNECTIVITY ===');
      final connectivityResult = await Connectivity().checkConnectivity();
      debugPrint('Connectivity result: $connectivityResult');
      
      if (connectivityResult.contains(ConnectivityResult.none) || 
          connectivityResult.isEmpty) {
        debugPrint('ERROR: No network connection');
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _error = 'No internet connection. Please check your network and try again.';
        });
        _animationController.stop();
        AppHaptics.mediumImpact();
        return;
      }
      debugPrint('Network connectivity: OK');

      // Check if file is an image
      debugPrint('=== CHECKING FILE TYPE ===');
      final extension = widget.file.path.toLowerCase().split('.').last;
      debugPrint('File extension: $extension');
      
      if (extension == 'pdf') {
        debugPrint('ERROR: PDF file not supported');
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _error = 'PDF files are not supported. Please use an image file (JPG, PNG).';
        });
        _animationController.stop();
        AppHaptics.mediumImpact();
        return;
      }

      if (!['jpg', 'jpeg', 'png'].contains(extension)) {
        debugPrint('ERROR: Unsupported file type: $extension');
        if (!mounted) return;
        setState(() {
          _isProcessing = false;
          _error = 'This file type isn\'t supported. Please use an image file (JPG, PNG).';
        });
        _animationController.stop();
        AppHaptics.mediumImpact();
        return;
      }
      debugPrint('File type validation: OK');

      // Get file info
      final fileStat = await widget.file.stat();
      debugPrint('File size: ${fileStat.size} bytes (${(fileStat.size / 1024).toStringAsFixed(2)} KB)');
      debugPrint('File modified: ${fileStat.modified}');

      debugPrint('=== CREATING GEMINI SERVICE ===');
      _geminiService = GeminiTimetableService();
      debugPrint('Gemini service created');
      
      debugPrint('=== CALLING GEMINI EXTRACT ===');
      debugPrint('Passing file: ${widget.file.path}');
      final draftLectures = await _geminiService!.extractTimetableFromImage(widget.file);
      debugPrint('=== GEMINI EXTRACT COMPLETED ===');
      debugPrint('Received ${draftLectures.length} draft lectures');

      if (!mounted) {
        debugPrint('ERROR: Widget not mounted, cannot navigate');
        return;
      }

      // Success - navigate to preview screen
      debugPrint('=== NAVIGATING TO PREVIEW SCREEN ===');
      _geminiService = null;

      AppHaptics.selection();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => TimetablePreviewScreen(
            draftLectures: draftLectures,
            sourceFilePath: widget.file.path,
            sourceFileName: widget.file.path.split('/').last,
          ),
        ),
      );
      debugPrint('=== OCR PROCESSING SCREEN: SUCCESS ===');
    } catch (e, stackTrace) {
      debugPrint('=== OCR PROCESSING SCREEN: ERROR ===');
      debugPrint('Error type: ${e.runtimeType}');
      debugPrint('Error message: $e');
      debugPrint('Stack trace: $stackTrace');
      
      if (!mounted) {
        debugPrint('ERROR: Widget not mounted, cannot show error');
        return;
      }

      // Extract a user-friendly error message
      String errorMessage = e.toString();
      
      // Remove "Exception: " prefix if present
      errorMessage = errorMessage.replaceFirst(RegExp(r'^Exception:\s*'), '');
      
      // Remove class name prefixes like "FormatException: "
      errorMessage = errorMessage.replaceFirst(RegExp(r'^[A-Za-z]+Exception:\s*'), '');
      
      // If error is still too technical, use a generic message
      if (errorMessage.length > 200 || errorMessage.contains('at ') || errorMessage.contains('package:')) {
        errorMessage = 'Failed to process the timetable image. Please try another image or use manual entry.';
      }

      setState(() {
        _isProcessing = false;
        _error = errorMessage;
      });
      _animationController.stop();
      _geminiService = null;
      AppHaptics.mediumImpact();
    }
  }

  void _retry() {
    setState(() {
      _isProcessing = true;
      _error = null;
    });
    _animationController.repeat();
    _processGemini();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isProcessing, // Disable back navigation while processing
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: AppTheme.getBackgroundGradient(context),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: GlassmorphismCard(
                  padding: const EdgeInsets.all(48.0),
                  child: _isProcessing ? _buildProcessingUI() : _buildErrorUI(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingUI() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Scanning animation
          ScaleTransition(
            scale: _scaleAnimation,
            child: RotationTransition(
              turns: _rotationAnimation,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: AppTheme.gradientBlue,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.gradientBlue[0].withValues(alpha: 0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  CupertinoIcons.doc_text_search,
                  color: Colors.white,
                  size: 60,
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
          // Title
          Text(
            'Analyzing Timetable',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextPrimary
                  : AppTheme.lightTextPrimary,
              letterSpacing: -0.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          // Subtitle
          Text(
            'Using AI to extract your schedule…',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
              letterSpacing: -0.2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorUI() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Error icon
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            CupertinoIcons.exclamationmark_circle_fill,
            color: Colors.red,
            size: 50,
          ),
        ),
        const SizedBox(height: 32),
        // Error title
        Text(
          'Unable to Scan Document',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
            letterSpacing: -0.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        // Error message - make it user-friendly
        Text(
          _getFriendlyErrorMessage(_error),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
          textAlign: TextAlign.center,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 40),
        // Retry button
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: AppTheme.gradientBlue,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            onPressed: _retry,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.arrow_clockwise,
                  color: Colors.white,
                  size: 20,
                ),
                SizedBox(width: 12),
                Text(
                  'Retry',
                  style: TextStyle(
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
        const SizedBox(height: 16),
        // Back button
        CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () {
            AppHaptics.lightImpact();
            Navigator.of(context).pop();
          },
          child: Text(
            'Go Back',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
          ),
        ),
      ],
    );
  }

  /// Convert technical error messages to user-friendly ones
  String _getFriendlyErrorMessage(String? error) {
    if (error == null) {
      return 'Something went wrong. Please try again.';
    }

    final errorLower = error.toLowerCase();

    if (errorLower.contains('unsupported') || errorLower.contains('format')) {
      return 'This file type isn\'t supported. Please use an image (JPG, PNG) or PDF file.';
    }

    if (errorLower.contains('empty') || errorLower.contains('no text')) {
      return 'No text was found in this document. Please try a different file.';
    }

    if (errorLower.contains('does not exist')) {
      return 'The file could not be found. Please try uploading again.';
    }

    if (errorLower.contains('unable to read')) {
      return 'We couldn\'t read this file. Please make sure it\'s not corrupted and try again.';
    }

    // Default friendly message
    return 'We couldn\'t scan this document. Please try another file or use manual entry.';
  }
}

