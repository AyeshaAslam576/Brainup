import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Service for extracting text from image files using Google ML Kit
/// Currently supports: JPG, JPEG, PNG image formats
class OcrService {
  final TextRecognizer _textRecognizer;

  /// Creates an instance of OcrService
  /// Uses Latin script recognizer by default
  OcrService() : _textRecognizer = TextRecognizer();

  /// Extracts text from an image file
  /// 
  /// Supports: JPG, JPEG, PNG image formats
  /// PDF support is temporarily unavailable
  /// 
  /// Returns the extracted text as a cleaned plain string.
  /// Throws an exception if:
  /// - File doesn't exist
  /// - File is not a supported format
  /// - OCR processing fails
  /// 
  /// Note: Call [dispose()] when the service is no longer needed to close the recognizer.
  Future<String> extractTextFromFile(File file) async {
    // Validate file exists
    if (!await file.exists()) {
      throw Exception('The file could not be found. Please try uploading again.');
    }

    final extension = file.path.toLowerCase().split('.').last;
    
    // Check if PDF - currently not supported
    if (extension == 'pdf') {
      throw Exception(
        'PDF scanning is temporarily unavailable. Please use an image file (JPG, PNG) instead.',
      );
    }
    
    // Check if image
    if (!_isSupportedImageFormat(extension)) {
      throw Exception(
        'This file type isn\'t supported. Please use an image file (JPG, PNG).',
      );
    }

    return await _extractTextFromImage(file);
  }

  /// Extracts text from an image file
  Future<String> _extractTextFromImage(File file) async {
    try {
      // Create input image from file
      final inputImage = InputImage.fromFilePath(file.path);

      // Recognize text
      final RecognizedText recognizedText =
          await _textRecognizer.processImage(inputImage);

      // Extract and clean text
      return _cleanText(recognizedText.text);
    } catch (e) {
      throw Exception('Unable to read text from image. Please try another file.');
    }
  }


  /// Checks if the file extension is a supported image format
  bool _isSupportedImageFormat(String extension) {
    final supportedFormats = ['jpg', 'jpeg', 'png'];
    return supportedFormats.contains(extension.toLowerCase());
  }

  /// Cleans extracted text by removing extra blank lines
  /// 
  /// - Removes leading/trailing whitespace
  /// - Removes multiple consecutive blank lines (keeps max 1 blank line)
  /// - Preserves single blank lines for readability
  String _cleanText(String rawText) {
    if (rawText.isEmpty) {
      return '';
    }

    // Split into lines and trim each line
    final lines = rawText.split('\n').map((line) => line.trim()).toList();

    // Remove excessive blank lines (more than 1 consecutive blank line)
    final cleanedLines = <String>[];
    bool previousLineWasBlank = false;

    for (final line in lines) {
      final isBlank = line.isEmpty;

      if (isBlank && previousLineWasBlank) {
        // Skip consecutive blank lines
        continue;
      }

      cleanedLines.add(line);
      previousLineWasBlank = isBlank;
    }

    // Join lines back together and trim leading/trailing whitespace
    final cleanedText = cleanedLines.join('\n').trim();

    return cleanedText;
  }

  /// Disposes the text recognizer
  /// Call this when the service is no longer needed
  void dispose() {
    _textRecognizer.close();
  }
}

