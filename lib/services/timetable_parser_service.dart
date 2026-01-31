import '../data/models/lecture.dart';

/// Model for a draft lecture entry parsed from OCR text
class DraftLecture {
  final String subjectName;
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final int startTime; // minutes since midnight
  final int endTime; // minutes since midnight
  final String? room; // Room/lab identifier (optional)
  final String? instructor; // Instructor name (optional)
  final double confidence; // 0.0 to 1.0 (overall confidence)
  
  // Field-level confidence scores
  final double subjectConfidence; // 0.0 to 1.0
  final double dayConfidence; // 0.0 to 1.0
  final double timeConfidence; // 0.0 to 1.0
  
  // Validation flags
  final bool hasSubject;
  final bool hasDay;
  final bool hasStartTime;
  final bool hasEndTime;
  final bool isValid;

  DraftLecture({
    required this.subjectName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.room,
    this.instructor,
    this.confidence = 0.5,
    this.subjectConfidence = 0.5,
    this.dayConfidence = 0.5,
    this.timeConfidence = 0.5,
    this.hasSubject = true,
    this.hasDay = true,
    this.hasStartTime = true,
    this.hasEndTime = true,
  }) : isValid = _calculateValidity(
          subjectName: subjectName,
          dayOfWeek: dayOfWeek,
          startTime: startTime,
          endTime: endTime,
          hasSubject: hasSubject,
          hasDay: hasDay,
          hasStartTime: hasStartTime,
          hasEndTime: hasEndTime,
        );

  static bool _calculateValidity({
    required String subjectName,
    required int dayOfWeek,
    required int startTime,
    required int endTime,
    required bool hasSubject,
    required bool hasDay,
    required bool hasStartTime,
    required bool hasEndTime,
  }) {
    // Valid if all required fields are present and times are valid
    return hasSubject &&
        hasDay &&
        hasStartTime &&
        hasEndTime &&
        subjectName.trim().isNotEmpty &&
        dayOfWeek >= 1 &&
        dayOfWeek <= 7 &&
        startTime >= 0 &&
        startTime < 1440 &&
        endTime > startTime &&
        endTime <= 1440;
  }

  /// Check if this draft has low confidence
  bool get isLowConfidence => confidence < 0.6;

  /// Check if this draft is incomplete
  bool get isIncomplete => !isValid;

  /// Get validation issues
  List<String> getValidationIssues() {
    final issues = <String>[];
    if (!hasSubject || subjectName.trim().isEmpty) {
      issues.add('Missing subject name');
    }
    if (!hasDay || dayOfWeek < 1 || dayOfWeek > 7) {
      issues.add('Missing or invalid day');
    }
    if (!hasStartTime || startTime < 0 || startTime >= 1440) {
      issues.add('Missing or invalid start time');
    }
    if (!hasEndTime || endTime <= startTime || endTime > 1440) {
      issues.add('Missing or invalid end time');
    }
    return issues;
  }

  /// Convert to ISAR Lecture format
  Lecture toLecture({
    required int subjectId,
    required String subjectName,
  }) {
    return Lecture.create(
      subjectId: subjectId,
      subjectName: subjectName,
      dayOfWeek: dayOfWeek,
      startTime: startTime,
      endTime: endTime,
      room: room?.trim().isEmpty == true ? null : room?.trim(),
    );
  }
}

/// Service for parsing OCR-extracted timetable text into structured lecture entries
class TimetableParserService {
  // Day keywords mapping
  static const Map<String, int> _dayKeywords = {
    'monday': 1,
    'mon': 1,
    'tuesday': 2,
    'tue': 2,
    'tues': 2,
    'wednesday': 3,
    'wed': 3,
    'thursday': 4,
    'thu': 4,
    'thur': 4,
    'thurs': 4,
    'friday': 5,
    'fri': 5,
    'saturday': 6,
    'sat': 6,
    'sunday': 7,
    'sun': 7,
  };

  /// Parse OCR text and extract draft lectures
  /// Returns list of draft lectures with confidence scores
  List<DraftLecture> parseTimetableText(String ocrText) {
    final List<DraftLecture> lectures = [];
    
    if (ocrText.trim().isEmpty) {
      return lectures;
    }

    // Normalize text: lowercase, remove extra whitespace
    final normalizedText = _normalizeText(ocrText);
    
    // Split into lines for processing
    final lines = normalizedText.split('\n').where((line) => line.trim().isNotEmpty).toList();
    
    // Strategy 1: Look for time patterns with day keywords
    lectures.addAll(_parseByTimeAndDayPattern(lines));
    
    // Strategy 2: Look for structured table-like patterns
    lectures.addAll(_parseTablePattern(lines));
    
    // Strategy 3: Look for subject-time-day patterns
    lectures.addAll(_parseSubjectTimeDayPattern(lines));
    
    // Remove duplicates and sort by confidence
    final uniqueLectures = _removeDuplicates(lectures);
    uniqueLectures.sort((a, b) => b.confidence.compareTo(a.confidence));
    
    return uniqueLectures;
  }

  /// Normalize text for parsing
  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Parse using time and day patterns
  /// Pattern: "Monday 9:00 AM - 10:30 AM Mathematics"
  List<DraftLecture> _parseByTimeAndDayPattern(List<String> lines) {
    final List<DraftLecture> lectures = [];
    
    // Time pattern: HH:MM (12-hour or 24-hour)
    final timePattern = RegExp(
      r'(\d{1,2}):(\d{2})\s*(am|pm|AM|PM)?',
      caseSensitive: false,
    );
    
    // Time range pattern: "9:00 - 10:30" or "9:00 AM - 10:30 AM"
    final timeRangePattern = RegExp(
      r'(\d{1,2}):(\d{2})\s*(am|pm|AM|PM)?\s*[-–—]\s*(\d{1,2}):(\d{2})\s*(am|pm|AM|PM)?',
      caseSensitive: false,
    );

    for (final line in lines) {
      // Find day keyword
      int? dayOfWeek;
      for (final entry in _dayKeywords.entries) {
        if (line.contains(entry.key)) {
          dayOfWeek = entry.value;
          break;
        }
      }
      
      if (dayOfWeek == null) continue;

      // Find time range
      final timeRangeMatch = timeRangePattern.firstMatch(line);
      if (timeRangeMatch != null) {
        final startHour = int.parse(timeRangeMatch.group(1)!);
        final startMinute = int.parse(timeRangeMatch.group(2)!);
        final startPeriod = timeRangeMatch.group(3)?.toLowerCase();
        final endHour = int.parse(timeRangeMatch.group(4)!);
        final endMinute = int.parse(timeRangeMatch.group(5)!);
        final endPeriod = timeRangeMatch.group(6)?.toLowerCase();

        final startTime = _convertToMinutes(startHour, startMinute, startPeriod);
        final endTime = _convertToMinutes(endHour, endMinute, endPeriod);

        if (startTime != null && endTime != null && endTime > startTime) {
          // Extract subject name (text after time range, before day)
          final subjectName = _extractSubjectName(line, timeRangeMatch.start, timeRangeMatch.end);
          
          if (subjectName.isNotEmpty) {
            final subjectConf = _calculateSubjectConfidence(subjectName);
            
            lectures.add(DraftLecture(
              subjectName: subjectName,
              dayOfWeek: dayOfWeek,
              startTime: startTime,
              endTime: endTime,
              confidence: (subjectConf + 1.0 + 1.0) / 3.0, // High confidence for structured pattern
              subjectConfidence: subjectConf,
              dayConfidence: 1.0,
              timeConfidence: 1.0,
              hasSubject: subjectName.trim().isNotEmpty,
              hasDay: true,
              hasStartTime: true,
              hasEndTime: true,
            ));
          } else {
            // Missing subject - create with low confidence
            lectures.add(DraftLecture(
              subjectName: '',
              dayOfWeek: dayOfWeek,
              startTime: startTime,
              endTime: endTime,
              confidence: 0.4, // Low confidence - missing subject
              subjectConfidence: 0.0,
              dayConfidence: 1.0,
              timeConfidence: 1.0,
              hasSubject: false,
              hasDay: true,
              hasStartTime: true,
              hasEndTime: true,
            ));
          }
        }
      } else {
        // Try to find two separate time patterns
        final timeMatches = timePattern.allMatches(line).toList();
        if (timeMatches.length >= 2) {
          final firstTime = _parseTime(timeMatches[0]);
          final secondTime = _parseTime(timeMatches[1]);
          
          if (firstTime != null && secondTime != null && secondTime > firstTime) {
            final subjectName = _extractSubjectName(line, timeMatches[0].start, timeMatches[1].end);
            
            if (subjectName.isNotEmpty) {
              final subjectConf = _calculateSubjectConfidence(subjectName);
              
              lectures.add(DraftLecture(
                subjectName: subjectName,
                dayOfWeek: dayOfWeek,
                startTime: firstTime,
                endTime: secondTime,
                confidence: (subjectConf + 1.0 + 0.9) / 3.0, // Slightly lower for separate times
                subjectConfidence: subjectConf,
                dayConfidence: 1.0,
                timeConfidence: 0.9,
                hasSubject: subjectName.trim().isNotEmpty,
                hasDay: true,
                hasStartTime: true,
                hasEndTime: true,
              ));
            }
          }
        }
      }
    }

    return lectures;
  }

  /// Parse table-like patterns (rows with columns)
  List<DraftLecture> _parseTablePattern(List<String> lines) {
    final List<DraftLecture> lectures = [];
    
    // Look for lines that might be table rows
    // Pattern: "Subject | Day | Time"
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      
      // Check if line contains separators (|, tab, multiple spaces)
      if (line.contains('|') || line.contains('\t') || _hasMultipleSpaces(line)) {
        final parts = line.split(RegExp(r'[|\t]|  +')).map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
        
        if (parts.length >= 3) {
          // Try to identify which part is what
          String? subjectName;
          int? dayOfWeek;
          int? startTime;
          int? endTime;

          for (final part in parts) {
            // Check for day
            for (final entry in _dayKeywords.entries) {
              if (part.contains(entry.key)) {
                dayOfWeek = entry.value;
                break;
              }
            }
            
            // Check for time
            final timeMatch = RegExp(r'(\d{1,2}):(\d{2})\s*(am|pm|AM|PM)?').firstMatch(part);
            if (timeMatch != null) {
              final time = _parseTime(timeMatch);
              if (time != null) {
                startTime ??= time;
                endTime ??= time;
              }
            }
            
            // Subject is likely the longest part or doesn't match day/time
            if (!part.contains(RegExp(r'\d{1,2}:\d{2}')) && 
                !_dayKeywords.keys.any((day) => part.contains(day))) {
              subjectName ??= part;
              if (part.length > subjectName.length) {
                subjectName = part;
              }
            }
          }

          // Calculate confidence based on what was found
          if (subjectName != null && 
              dayOfWeek != null && 
              startTime != null && 
              endTime != null &&
              endTime > startTime) {
            final subjectConf = _calculateSubjectConfidence(subjectName);
            const dayConf = 0.9; // Slightly lower for table parsing
            const timeConf = 0.9;
            
            lectures.add(DraftLecture(
              subjectName: subjectName,
              dayOfWeek: dayOfWeek,
              startTime: startTime,
              endTime: endTime,
              confidence: (subjectConf + dayConf + timeConf) / 3.0,
              subjectConfidence: subjectConf,
              dayConfidence: dayConf,
              timeConfidence: timeConf,
              hasSubject: subjectName.trim().isNotEmpty,
              hasDay: true,
              hasStartTime: true,
              hasEndTime: true,
            ));
          } else {
            // Incomplete entry - create with low confidence
            final subjectConf = subjectName != null ? 0.5 : 0.0;
            final dayConf = dayOfWeek != null ? 0.5 : 0.0;
            final timeConf = (startTime != null && endTime != null) ? 0.5 : 0.0;
            
            lectures.add(DraftLecture(
              subjectName: subjectName ?? '',
              dayOfWeek: dayOfWeek ?? 1,
              startTime: startTime ?? 0,
              endTime: endTime ?? 0,
              confidence: 0.3, // Very low confidence for incomplete
              subjectConfidence: subjectConf,
              dayConfidence: dayConf,
              timeConfidence: timeConf,
              hasSubject: subjectName != null && subjectName.trim().isNotEmpty,
              hasDay: dayOfWeek != null,
              hasStartTime: startTime != null,
              hasEndTime: endTime != null,
            ));
          }
        }
      }
    }

    return lectures;
  }

  /// Parse subject-time-day patterns
  /// Pattern: "Mathematics 9:00-10:30 Monday"
  List<DraftLecture> _parseSubjectTimeDayPattern(List<String> lines) {
    final List<DraftLecture> lectures = [];
    
    final timePattern = RegExp(
      r'(\d{1,2}):(\d{2})\s*(am|pm|AM|PM)?\s*[-–—]?\s*(\d{1,2}):(\d{2})\s*(am|pm|AM|PM)?',
      caseSensitive: false,
    );

    for (final line in lines) {
      // Find time range
      final timeMatch = timePattern.firstMatch(line);
      if (timeMatch == null) continue;

      final startHour = int.parse(timeMatch.group(1)!);
      final startMinute = int.parse(timeMatch.group(2)!);
      final startPeriod = timeMatch.group(3)?.toLowerCase();
      final endHour = int.parse(timeMatch.group(4)!);
      final endMinute = int.parse(timeMatch.group(5)!);
      final endPeriod = timeMatch.group(6)?.toLowerCase();

      final startTime = _convertToMinutes(startHour, startMinute, startPeriod);
      final endTime = _convertToMinutes(endHour, endMinute, endPeriod);

      if (startTime == null || endTime == null || endTime <= startTime) continue;

      // Find day
      int? dayOfWeek;
      for (final entry in _dayKeywords.entries) {
        if (line.contains(entry.key)) {
          dayOfWeek = entry.value;
          break;
        }
      }
      
      if (dayOfWeek == null) continue;

      // Extract subject (text before time, excluding day)
      final beforeTime = line.substring(0, timeMatch.start).trim();
      final subjectName = _cleanSubjectName(beforeTime);

      if (subjectName.isNotEmpty && subjectName.length >= 3) {
        final subjectConf = _calculateSubjectConfidence(subjectName);
        
        lectures.add(DraftLecture(
          subjectName: subjectName,
          dayOfWeek: dayOfWeek,
          startTime: startTime,
          endTime: endTime,
          confidence: (subjectConf + 1.0 + 0.9) / 3.0,
          subjectConfidence: subjectConf,
          dayConfidence: 1.0,
          timeConfidence: 0.9,
          hasSubject: true,
          hasDay: true,
          hasStartTime: true,
          hasEndTime: true,
        ));
      } else if (subjectName.isEmpty) {
        // Missing subject - create with low confidence
        lectures.add(DraftLecture(
          subjectName: '',
          dayOfWeek: dayOfWeek,
          startTime: startTime,
          endTime: endTime,
          confidence: 0.4, // Low confidence - missing subject
          subjectConfidence: 0.0,
          dayConfidence: 1.0,
          timeConfidence: 0.9,
          hasSubject: false,
          hasDay: true,
          hasStartTime: true,
          hasEndTime: true,
        ));
      }
    }

    return lectures;
  }

  /// Convert hour, minute, and period to minutes since midnight
  int? _convertToMinutes(int hour, int minute, String? period) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    int adjustedHour = hour;

    if (period != null) {
      // 12-hour format
      if (period == 'pm' || period == 'PM') {
        if (hour != 12) {
          adjustedHour = hour + 12;
        }
      } else if (period == 'am' || period == 'AM') {
        if (hour == 12) {
          adjustedHour = 0;
        }
      }
    } else {
      // 24-hour format assumed if no period
      // But if hour is 1-12, might be ambiguous - assume 24-hour for safety
    }

    if (adjustedHour < 0 || adjustedHour > 23) {
      return null;
    }

    return adjustedHour * 60 + minute;
  }

  /// Parse time from regex match
  int? _parseTime(RegExpMatch match) {
    final hour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '');
    final period = match.group(3)?.toLowerCase();

    if (hour == null || minute == null) {
      return null;
    }

    return _convertToMinutes(hour, minute, period);
  }

  /// Extract subject name from line, excluding time and day
  String _extractSubjectName(String line, int timeStart, int timeEnd) {
    // Get text before and after time
    final beforeTime = line.substring(0, timeStart).trim();
    final afterTime = line.substring(timeEnd).trim();
    
    // Remove day keywords
    String subject = beforeTime;
    for (final day in _dayKeywords.keys) {
      subject = subject.replaceAll(RegExp(day, caseSensitive: false), '').trim();
    }
    
    // If subject is too short, try after time
    if (subject.length < 3) {
      subject = afterTime;
      for (final day in _dayKeywords.keys) {
        subject = subject.replaceAll(RegExp(day, caseSensitive: false), '').trim();
      }
    }
    
    return _cleanSubjectName(subject);
  }

  /// Clean subject name (remove common noise, capitalize properly)
  String _cleanSubjectName(String raw) {
    return raw
        .replaceAll(RegExp(r'[^\w\s]', unicode: true), ' ') // Remove special chars except spaces
        .replaceAll(RegExp(r'\s+'), ' ') // Normalize spaces
        .trim()
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          // Capitalize first letter
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  /// Check if line has multiple consecutive spaces (table-like)
  bool _hasMultipleSpaces(String line) {
    return line.contains(RegExp(r'  +'));
  }

  /// Calculate confidence for subject name
  /// Based on length, character patterns, and common subject keywords
  double _calculateSubjectConfidence(String subjectName) {
    if (subjectName.trim().isEmpty) {
      return 0.0;
    }

    double confidence = 0.5; // Base confidence

    // Longer subject names are more likely to be valid
    if (subjectName.length >= 5) {
      confidence += 0.2;
    } else if (subjectName.length >= 3) {
      confidence += 0.1;
    } else {
      confidence -= 0.2; // Very short names are suspicious
    }

    // Check for common subject keywords (increases confidence)
    final subjectKeywords = [
      'mathematics', 'math', 'science', 'physics', 'chemistry',
      'biology', 'history', 'english', 'literature', 'geography',
      'computer', 'programming', 'art', 'music', 'physical',
      'economics', 'business', 'accounting', 'statistics',
    ];

    final lowerSubject = subjectName.toLowerCase();
    for (final keyword in subjectKeywords) {
      if (lowerSubject.contains(keyword)) {
        confidence += 0.2;
        break;
      }
    }

    // Check for suspicious patterns (decreases confidence)
    if (RegExp(r'^\d+$').hasMatch(subjectName.trim())) {
      confidence -= 0.3; // Just numbers
    }
    if (subjectName.trim().length < 2) {
      confidence -= 0.4; // Too short
    }

    return confidence.clamp(0.0, 1.0);
  }

  /// Remove duplicate lectures (same subject, day, and time)
  List<DraftLecture> _removeDuplicates(List<DraftLecture> lectures) {
    final Map<String, DraftLecture> unique = {};
    
    for (final lecture in lectures) {
      final key = '${lecture.subjectName}_${lecture.dayOfWeek}_${lecture.startTime}_${lecture.endTime}';
      
      // Keep the one with higher confidence
      if (!unique.containsKey(key) || unique[key]!.confidence < lecture.confidence) {
        unique[key] = lecture;
      }
    }
    
    return unique.values.toList();
  }
}

