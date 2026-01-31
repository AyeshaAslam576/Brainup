import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../services/timetable_parser_service.dart';

/// Service for extracting structured timetable data from images using Gemini AI
class GeminiTimetableService {
  static const String _apiKey = 'AIzaSyDZK4XMl3wVsfjle1yUQvyHrdulG8st-wo';
  String? _cachedModelName;
  
  // Use v1 API (more stable than v1beta)
  String _getApiUrl(String modelName) => 'https://generativelanguage.googleapis.com/v1/models/$modelName:generateContent';
  
  /// List available models and find a vision-capable one
  Future<String> _findAvailableVisionModel() async {
    if (_cachedModelName != null) return _cachedModelName!;
    
    debugPrint('=== LISTING AVAILABLE MODELS ===');
    try {
      final listUrl = 'https://generativelanguage.googleapis.com/v1/models?key=$_apiKey';
      final response = await http.get(Uri.parse(listUrl)).timeout(
        const Duration(seconds: 10),
      );
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final models = json['models'] as List<dynamic>? ?? [];
        
        debugPrint('Found ${models.length} available models');
        
        // Try these model names in order of preference
        final preferredModels = [
          'gemini-1.5-flash',
          'gemini-1.5-pro',
          'gemini-pro-vision',
          'gemini-2.0-flash-exp',
          'gemini-pro',
        ];
        
        // Check which models are available
        final availableModelNames = models
            .map((m) => (m as Map<String, dynamic>)['name'] as String?)
            .whereType<String>()
            .map((name) => name.replaceFirst('models/', ''))
            .toList();
        
        debugPrint('Available models: ${availableModelNames.join(", ")}');
        
        // Find first preferred model that's available
        for (final preferred in preferredModels) {
          if (availableModelNames.contains(preferred)) {
            debugPrint('✓ Using model: $preferred');
            _cachedModelName = preferred;
            return preferred;
          }
        }
        
        // If no preferred model found, use first available model
        if (availableModelNames.isNotEmpty) {
          final firstModel = availableModelNames.first;
          debugPrint('⚠ Using first available model: $firstModel');
          _cachedModelName = firstModel;
          return firstModel;
        }
      }
    } catch (e) {
      debugPrint('ERROR listing models: $e');
    }
    
    // Fallback to gemini-pro-vision if listing fails
    debugPrint('⚠ Using fallback model: gemini-pro-vision');
    _cachedModelName = 'gemini-pro-vision';
    return 'gemini-pro-vision';
  }

  /// Extract structured timetable data from an image file
  /// 
  /// Returns a list of DraftLecture objects parsed from the image
  /// Throws an exception if:
  /// - File doesn't exist
  /// - Network request fails
  /// - Response is malformed
  Future<List<DraftLecture>> extractTimetableFromImage(File imageFile) async {
    debugPrint('=== GEMINI SERVICE: EXTRACT TIMETABLE START ===');
    debugPrint('Image file path: ${imageFile.path}');
    debugPrint('Image file absolute path: ${imageFile.absolute.path}');
    
    final fileExists = await imageFile.exists();
    debugPrint('File exists check: $fileExists');
    
    if (!fileExists) {
      debugPrint('ERROR: File does not exist at path: ${imageFile.path}');
      throw Exception('The image file could not be found. Please try uploading again.');
    }

    try {
      // Read image bytes
      debugPrint('=== READING IMAGE BYTES ===');
      final imageBytes = await imageFile.readAsBytes();
      debugPrint('Image bytes read successfully');
      debugPrint('Image bytes length: ${imageBytes.length} bytes');
      
      // Check image size (Gemini has limits - typically 20MB for images)
      const maxSizeBytes = 20 * 1024 * 1024; // 20MB
      if (imageBytes.length > maxSizeBytes) {
        throw Exception(
          'Image is too large (${(imageBytes.length / 1024 / 1024).toStringAsFixed(1)}MB). '
          'Please use an image smaller than 20MB.',
        );
      }
      
      if (imageBytes.isEmpty) {
        throw Exception('The image file is empty. Please try another file.');
      }

      // Determine MIME type from file extension
      debugPrint('=== DETERMINING MIME TYPE ===');
      final extension = imageFile.path.toLowerCase().split('.').last;
      debugPrint('File extension: $extension');
      final mimeType = _getMimeType(extension);
      debugPrint('MIME type determined: $mimeType');
      
      if (mimeType == 'image/jpeg' && !['jpg', 'jpeg'].contains(extension)) {
        debugPrint('WARNING: Extension mismatch but continuing');
      }

      // Create the prompt
      debugPrint('=== BUILDING PROMPT ===');
      final prompt = _buildPrompt();
      debugPrint('Prompt length: ${prompt.length} characters');
      debugPrint('Prompt preview (first 200 chars): ${prompt.substring(0, prompt.length > 200 ? 200 : prompt.length)}...');

      // Encode image to base64
      debugPrint('=== ENCODING IMAGE TO BASE64 ===');
      final base64Image = base64Encode(imageBytes);
      debugPrint('Base64 encoded length: ${base64Image.length} characters');

      // Create request payload
      debugPrint('=== CREATING REQUEST PAYLOAD ===');
      final requestBody = {
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Image,
                }
              }
            ]
          }
        ]
      };

      // Find available model
      final modelName = await _findAvailableVisionModel();
      final apiUrl = _getApiUrl(modelName);
      
      debugPrint('Request payload created');
      debugPrint('API URL: $apiUrl');
      debugPrint('API Key: ${_apiKey.substring(0, 10)}...${_apiKey.substring(_apiKey.length - 5)}');
      debugPrint('Model: $modelName');
      debugPrint('Image size: ${(imageBytes.length / 1024).toStringAsFixed(2)} KB');
      debugPrint('MIME type: $mimeType');

      // Make HTTP request
      debugPrint('=== SENDING HTTP REQUEST ===');
      final stopwatch = Stopwatch()..start();
      
      final response = await http.post(
        Uri.parse('$apiUrl?key=$_apiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          debugPrint('ERROR: Request timed out after 60 seconds');
          throw Exception('Request timed out. Please check your internet connection and try again.');
        },
      );
      
      stopwatch.stop();
      debugPrint('=== HTTP RESPONSE RECEIVED ===');
      debugPrint('Response status code: ${response.statusCode}');
      debugPrint('Response time: ${stopwatch.elapsedMilliseconds}ms');
      debugPrint('Response body length: ${response.body.length}');

      // Check HTTP status
      if (response.statusCode != 200) {
        debugPrint('ERROR: HTTP ${response.statusCode}');
        debugPrint('Response body: ${response.body}');
        final errorBody = jsonDecode(response.body) as Map<String, dynamic>;
        final errorMessage = errorBody['error']?['message'] ?? 'Unknown error';
        
        // If model not found, try with v1beta API
        if (response.statusCode == 404 && errorMessage.contains('not found')) {
          debugPrint('=== TRYING FALLBACK: v1beta API ===');
          final v1betaUrl = 'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent';
          final fallbackResponse = await http.post(
            Uri.parse('$v1betaUrl?key=$_apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          ).timeout(const Duration(seconds: 60));
          
          if (fallbackResponse.statusCode == 200) {
            debugPrint('✓ v1beta API worked!');
            // Continue with fallback response
            final fallbackJson = jsonDecode(fallbackResponse.body) as Map<String, dynamic>;
            return _parseResponse(fallbackJson);
          } else {
            debugPrint('ERROR: v1beta also failed with ${fallbackResponse.statusCode}');
            final fallbackError = jsonDecode(fallbackResponse.body) as Map<String, dynamic>;
            final fallbackErrorMsg = fallbackError['error']?['message'] ?? 'Unknown error';
            throw Exception('API error: $fallbackErrorMsg\n\nTried both v1 and v1beta APIs with model $modelName. Your API key may not have access to vision models. Please check your Google AI Studio settings.');
          }
        }
        
        throw Exception('API error: $errorMessage');
      }

      // Parse response JSON
      debugPrint('=== PARSING RESPONSE JSON ===');
      final responseJson = jsonDecode(response.body) as Map<String, dynamic>;
      
      return _parseResponse(responseJson);
    } on FormatException catch (e) {
      throw Exception(
        'Unable to parse timetable data: ${e.message}. Please try another image or use manual entry.',
      );
    } catch (e) {
      final errorStr = e.toString().toLowerCase();
      
      // Check for specific API errors
      if (errorStr.contains('api key') || errorStr.contains('invalid api key') || errorStr.contains('authentication')) {
        throw Exception('API key error. Please check your API configuration.');
      }
      
      if (errorStr.contains('quota') || errorStr.contains('limit') || errorStr.contains('rate limit')) {
        throw Exception('API limit reached. Please try again later or check your API quota.');
      }
      
      if (errorStr.contains('network') || errorStr.contains('connection') || errorStr.contains('timeout')) {
        throw Exception('Network error. Please check your internet connection and try again.');
      }
      
      if (errorStr.contains('safety') || errorStr.contains('blocked') || errorStr.contains('content policy')) {
        throw Exception('Content blocked by safety filters. Please try a different image.');
      }
      
      // Re-throw with more context
      throw Exception('Failed to process image: ${e.toString().replaceFirst('Exception: ', '')}');
    }
  }

  /// Parse API response and extract DraftLectures
  Future<List<DraftLecture>> _parseResponse(Map<String, dynamic> responseJson) async {
    // Check for prompt feedback (safety filters)
    if (responseJson.containsKey('promptFeedback')) {
      final feedback = responseJson['promptFeedback'] as Map<String, dynamic>?;
      if (feedback != null && feedback.containsKey('blockReason')) {
        final blockReason = feedback['blockReason'];
        debugPrint('ERROR: Content blocked by safety filters: $blockReason');
        throw Exception(
          'Content blocked: $blockReason. Please try a different image.',
        );
      }
    }

    // Extract text from candidates
    final candidates = responseJson['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      debugPrint('ERROR: No candidates in response');
      throw Exception('No data extracted from the timetable. Please try another image.');
    }

    final firstCandidate = candidates.first as Map<String, dynamic>;
    final finishReason = firstCandidate['finishReason'] as String?;
    
    if (finishReason != null && finishReason != 'STOP') {
      debugPrint('ERROR: AI processing stopped with reason: $finishReason');
      throw Exception(
        'AI processing stopped: $finishReason. Please try again.',
      );
    }

    final content = firstCandidate['content'] as Map<String, dynamic>?;
    if (content == null) {
      debugPrint('ERROR: No content in candidate');
      throw Exception('No data extracted from the timetable. Please try another image.');
    }

    final parts = content['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      debugPrint('ERROR: No parts in content');
      throw Exception('No data extracted from the timetable. Please try another image.');
    }

    final textPart = parts.firstWhere(
      (part) => (part as Map<String, dynamic>).containsKey('text'),
      orElse: () => null,
    );

    if (textPart == null) {
      debugPrint('ERROR: No text part in response');
      throw Exception('No data extracted from the timetable. Please try another image.');
    }

    final responseText = (textPart as Map<String, dynamic>)['text'] as String? ?? '';
    debugPrint('Response text length: ${responseText.length}');
    
    if (responseText.isEmpty) {
      debugPrint('ERROR: Response text is empty');
      throw Exception('No data extracted from the timetable. Please try another image.');
    }
    
    debugPrint('Response text received successfully');

    // Debug: Log response for troubleshooting
    debugPrint('=== GEMINI DEBUG ===');
    debugPrint('Response length: ${responseText.length}');
    debugPrint('Response preview (first 1000 chars):');
    debugPrint(responseText.length > 1000 
        ? responseText.substring(0, 1000) 
        : responseText);
    debugPrint('=== END DEBUG ===');

    // Extract JSON from response (handle markdown code blocks)
    final jsonText = _extractJsonFromResponse(responseText);
    
    debugPrint('=== JSON EXTRACTION DEBUG ===');
    debugPrint('Extracted JSON length: ${jsonText.length}');
    debugPrint('Extracted JSON preview (first 500 chars):');
    debugPrint(jsonText.length > 500 
        ? jsonText.substring(0, 500) 
        : jsonText);
    debugPrint('Starts with [: ${jsonText.trim().startsWith('[')}');
    debugPrint('=== END JSON DEBUG ===');

    if (jsonText.isEmpty || !jsonText.trim().startsWith('[')) {
      // Include the actual response in the error for debugging
      final errorDetails = responseText.length > 200 
          ? '${responseText.substring(0, 200)}...' 
          : responseText;
      throw Exception(
        'Invalid response format from AI. Received: $errorDetails\n\n'
        'The image might not contain a recognizable timetable. Please try another image or use manual entry.',
      );
    }

    // Parse JSON to DraftLecture list
    return _parseJsonToDraftLectures(jsonText);
  }

  /// Build the structured prompt for Gemini
  String _buildPrompt() {
    return '''You are a timetable parser. Extract all lectures from this timetable image.

CRITICAL: You MUST return ONLY valid JSON. No markdown, no explanations, no text before or after the JSON array.

Analyze the table structure carefully:
- Identify days of the week (Monday, Tuesday, Wednesday, Thursday, Friday, Saturday, Sunday)
- Identify time slots (start and end times in 24-hour format)
- Match subjects/courses to their corresponding day and time
- Extract room/lab identifiers if present
- Extract instructor names if present
- Handle merged cells (multi-period classes) by creating separate entries for each time slot

Return a JSON array where each lecture has:
- day: "Monday" | "Tuesday" | "Wednesday" | "Thursday" | "Friday" | "Saturday" | "Sunday" (required)
- start_time: "HH:MM" format in 24-hour time (e.g., "08:30", "14:00") (required)
- end_time: "HH:MM" format in 24-hour time (e.g., "09:20", "15:00") (required)
- subject: string (course/subject name) (required)
- room: string (room/lab identifier, optional, can be empty string "")
- instructor: string (instructor name, optional, can be empty string "")

RULES:
1. Return ONLY the JSON array, nothing else
2. IMPORTANT: If a class spans multiple consecutive periods (e.g., 2:10-3:00, 3:00-3:50, 3:50-4:40), 
   create SEPARATE entries for each time slot. Do NOT merge them into one entry.
3. All times must be in 24-hour format (00:00 to 23:59)
4. Day names must be exact: Monday, Tuesday, Wednesday, Thursday, Friday, Saturday, Sunday
5. If you cannot determine a required field, skip that entry entirely
6. Do NOT include any text, explanations, or markdown code blocks
7. For labs that span multiple periods, create separate entries - the app will merge consecutive slots automatically

Example output (this is the EXACT format you must return):
[
  {
    "day": "Monday",
    "start_time": "08:30",
    "end_time": "09:20",
    "subject": "Machine Learning",
    "room": "IT Lab-1",
    "instructor": "Dr. Rehan Ashraf"
  },
  {
    "day": "Tuesday",
    "start_time": "09:30",
    "end_time": "10:20",
    "subject": "Information Security",
    "room": "R-7",
    "instructor": "Dr. Shahbaz Ahmad"
  }
]''';
  }

  /// Extract JSON from response text (handles markdown code blocks)
  String _extractJsonFromResponse(String responseText) {
    // Remove markdown code blocks if present
    String cleaned = responseText.trim();
    
    // Remove ```json or ``` markers
    if (cleaned.startsWith('```')) {
      final lines = cleaned.split('\n');
      // Skip first line (```json or ```)
      // Skip last line (```)
      if (lines.length > 2) {
        cleaned = lines.sublist(1, lines.length - 1).join('\n');
      } else if (lines.length == 2) {
        cleaned = lines[1].replaceAll('```', '');
      }
    }
    
    // Remove any leading/trailing text before/after JSON
    // Find JSON array start
    final jsonStart = cleaned.indexOf('[');
    final jsonEnd = cleaned.lastIndexOf(']');
    
    if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
      return cleaned.substring(jsonStart, jsonEnd + 1);
    }
    
    // If no array found, try to find any JSON object
    final objStart = cleaned.indexOf('{');
    final objEnd = cleaned.lastIndexOf('}');
    if (objStart != -1 && objEnd != -1 && objEnd > objStart) {
      // Wrap single object in array
      return '[${cleaned.substring(objStart, objEnd + 1)}]';
    }
    
    return cleaned;
  }

  /// Parse JSON string to list of DraftLecture objects
  List<DraftLecture> _parseJsonToDraftLectures(String jsonText) {
    try {
      debugPrint('=== PARSING JSON ===');
      final jsonData = jsonDecode(jsonText) as List;
      debugPrint('JSON decoded successfully. Found ${jsonData.length} items.');
      final lectures = <DraftLecture>[];

      for (final item in jsonData) {
        final map = item as Map<String, dynamic>;
        
        // Parse day
        final dayStr = (map['day'] as String? ?? '').trim();
        final dayOfWeek = _parseDayOfWeek(dayStr);
        if (dayOfWeek == null) {
          debugPrint('Skipping item: Invalid day "$dayStr"');
          continue;
        }

        // Parse times
        final startTimeStr = (map['start_time'] as String? ?? '').trim();
        final endTimeStr = (map['end_time'] as String? ?? '').trim();
        
        final startTime = _parseTimeToMinutes(startTimeStr);
        final endTime = _parseTimeToMinutes(endTimeStr);
        
        if (startTime == null || endTime == null || endTime <= startTime) {
          debugPrint('Skipping item: Invalid times start=$startTimeStr end=$endTimeStr');
          continue;
        }

        // Parse subject
        final subject = (map['subject'] as String? ?? '').trim();
        if (subject.isEmpty) {
          debugPrint('Skipping item: Empty subject');
          continue;
        }
        
        // Parse room (optional)
        final room = (map['room'] as String? ?? '').trim();
        final roomValue = room.isEmpty ? null : room;
        
        // Parse instructor (optional)
        final instructor = (map['instructor'] as String? ?? '').trim();
        final instructorValue = instructor.isEmpty ? null : instructor;
        
        debugPrint('Adding lecture: $subject on day $dayOfWeek from $startTimeStr to $endTimeStr');
        debugPrint('  Room: ${roomValue ?? "null"}');
        debugPrint('  Instructor: ${instructorValue ?? "null"}');

        // Create DraftLecture
        lectures.add(
          DraftLecture(
            subjectName: subject,
            dayOfWeek: dayOfWeek,
            startTime: startTime,
            endTime: endTime,
            room: roomValue,
            instructor: instructorValue,
            confidence: 0.9, // High confidence from AI
            subjectConfidence: 0.9,
            dayConfidence: 0.9,
            timeConfidence: 0.9,
          ),
        );
      }

      debugPrint('Total valid lectures parsed: ${lectures.length}');
      debugPrint('=== END PARSING ===');

      if (lectures.isEmpty) {
        throw FormatException(
          'No valid lectures found in the extracted data. The AI might not have recognized the timetable format. Please try another image or use manual entry.',
        );
      }

      // Merge consecutive time slots with same subject/room as labs
      final mergedLectures = _mergeConsecutiveLabSlots(lectures);
      debugPrint('After lab merging: ${mergedLectures.length} lectures');
      
      return mergedLectures;
    } on FormatException {
      rethrow; // Re-throw FormatException as-is
    } catch (e) {
      throw FormatException('Invalid JSON format from AI response: $e');
    }
  }

  /// Parse day string to day of week (1 = Monday, 7 = Sunday)
  int? _parseDayOfWeek(String dayStr) {
    final dayLower = dayStr.toLowerCase();
    switch (dayLower) {
      case 'monday':
      case 'mon':
      case 'mo':
        return 1;
      case 'tuesday':
      case 'tue':
      case 'tu':
        return 2;
      case 'wednesday':
      case 'wed':
      case 'we':
        return 3;
      case 'thursday':
      case 'thu':
      case 'th':
        return 4;
      case 'friday':
      case 'fri':
      case 'fr':
        return 5;
      case 'saturday':
      case 'sat':
      case 'sa':
        return 6;
      case 'sunday':
      case 'sun':
      case 'su':
        return 7;
      default:
        return null;
    }
  }

  /// Parse time string (HH:MM) to minutes since midnight
  int? _parseTimeToMinutes(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length != 2) return null;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);

      if (hour == null || minute == null) return null;
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;

      return hour * 60 + minute;
    } catch (_) {
      return null;
    }
  }

  /// Get MIME type from file extension
  String _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg'; // Default fallback
    }
  }

  /// Merge consecutive time slots with same subject/room into single lab entry
  List<DraftLecture> _mergeConsecutiveLabSlots(List<DraftLecture> lectures) {
    if (lectures.length < 2) return lectures;
    
    // Sort by day, then by start time
    final sorted = List<DraftLecture>.from(lectures)
      ..sort((a, b) {
        if (a.dayOfWeek != b.dayOfWeek) {
          return a.dayOfWeek.compareTo(b.dayOfWeek);
        }
        return a.startTime.compareTo(b.startTime);
      });
    
    final merged = <DraftLecture>[];
    DraftLecture? currentLab;
    
    for (final lecture in sorted) {
      if (currentLab == null) {
        currentLab = lecture;
        continue;
      }
      
      // Check if this lecture can be merged with current lab
      // Conditions: same day, same subject, same room (or both null), consecutive times
      final canMerge = 
          currentLab.dayOfWeek == lecture.dayOfWeek &&
          currentLab.subjectName == lecture.subjectName &&
          (currentLab.room == null || lecture.room == null || 
           currentLab.room == lecture.room) &&
          currentLab.endTime == lecture.startTime; // Consecutive (no gap)
      
      if (canMerge) {
        // Merge: extend end time to include this lecture
        currentLab = DraftLecture(
          subjectName: currentLab.subjectName,
          dayOfWeek: currentLab.dayOfWeek,
          startTime: currentLab.startTime,
          endTime: lecture.endTime, // Extended end time
          room: currentLab.room ?? lecture.room,
          instructor: currentLab.instructor ?? lecture.instructor,
          confidence: (currentLab.confidence + lecture.confidence) / 2,
          subjectConfidence: (currentLab.subjectConfidence + lecture.subjectConfidence) / 2,
          dayConfidence: (currentLab.dayConfidence + lecture.dayConfidence) / 2,
          timeConfidence: (currentLab.timeConfidence + lecture.timeConfidence) / 2,
        );
      } else {
        // Save current lab and start new one
        merged.add(currentLab);
        currentLab = lecture;
      }
    }
    
    // Add the last lab
    if (currentLab != null) {
      merged.add(currentLab);
    }
    
    return merged;
  }
}
