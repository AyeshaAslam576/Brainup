import '../data/models/lecture.dart';
import '../models/conflict_model.dart';

/// Service for detecting and resolving conflicts in timetables
class ConflictDetectionService {
  /// Detect all conflicts in a list of lectures
  /// Note: For unsaved lectures (id == 0), conflicts are detected by comparing
  /// time slots and room assignments, not by ID
  static List<Conflict> detectConflicts(List<Lecture> lectures) {
    final conflicts = <Conflict>[];
    
    if (lectures.length < 2) return conflicts;

    // Group lectures by day for efficiency
    final lecturesByDay = <int, List<Lecture>>{};
    for (final lecture in lectures) {
      lecturesByDay.putIfAbsent(lecture.dayOfWeek, () => []).add(lecture);
    }

    // Check conflicts within each day
    for (final dayLectures in lecturesByDay.values) {
      // Sort by start time
      dayLectures.sort((a, b) => a.startTime.compareTo(b.startTime));

      // Check each pair of lectures
      for (int i = 0; i < dayLectures.length; i++) {
        for (int j = i + 1; j < dayLectures.length; j++) {
          final l1 = dayLectures[i];
          final l2 = dayLectures[j];

          // Skip if same lecture (compare by all identifying fields for unsaved lectures)
          if (l1.id != 0 && l2.id != 0 && l1.id == l2.id) continue;
          if (l1.id == 0 && l2.id == 0) {
            // Both unsaved - compare by content to avoid duplicate conflicts
            if (l1.subjectName == l2.subjectName &&
                l1.startTime == l2.startTime &&
                l1.endTime == l2.endTime &&
                l1.dayOfWeek == l2.dayOfWeek) {
              continue; // Same lecture, skip
            }
          }

          // Check for exact same time (highest severity)
          if (l1.startTime == l2.startTime && l1.endTime == l2.endTime) {
            conflicts.add(Conflict(
              lecture1: l1,
              lecture2: l2,
              type: ConflictType.sameTime,
              description: 'Both lectures at exactly the same time',
              severity: 5,
            ));
            continue;
          }

          // Check for time overlap
          if (_hasTimeOverlap(l1, l2)) {
            // Check if it's also a room conflict
            if (_hasRoomConflict(l1, l2)) {
              conflicts.add(Conflict(
                lecture1: l1,
                lecture2: l2,
                type: ConflictType.roomConflict,
                description: 'Same room at overlapping times',
                severity: 5,
              ));
            } else {
              conflicts.add(Conflict(
                lecture1: l1,
                lecture2: l2,
                type: ConflictType.timeOverlap,
                description: 'Time slots overlap',
                severity: _calculateOverlapSeverity(l1, l2),
              ));
            }
          } else if (_hasRoomConflict(l1, l2)) {
            // Room conflict without time overlap (consecutive lectures)
            // This is less severe but still worth noting
            conflicts.add(Conflict(
              lecture1: l1,
              lecture2: l2,
              type: ConflictType.roomConflict,
              description: 'Same room in consecutive time slots',
              severity: 2,
            ));
          }
        }
      }
    }

    return conflicts;
  }

  /// Check if two lectures have time overlap
  static bool _hasTimeOverlap(Lecture l1, Lecture l2) {
    if (l1.dayOfWeek != l2.dayOfWeek) return false;
    
    // Check if time ranges overlap
    return (l1.startTime < l2.endTime && l1.endTime > l2.startTime);
  }

  /// Check if two lectures have room conflict
  static bool _hasRoomConflict(Lecture l1, Lecture l2) {
    if (l1.room == null || l2.room == null) return false;
    if (l1.room!.trim().isEmpty || l2.room!.trim().isEmpty) return false;
    if (l1.room != l2.room) return false;
    
    // Only conflict if times overlap or are very close
    if (l1.dayOfWeek != l2.dayOfWeek) return false;
    
    // Check if overlapping or consecutive (within 10 minutes)
    final gap = (l1.endTime < l2.startTime) 
        ? l2.startTime - l1.endTime
        : l1.startTime - l2.endTime;
    
    return _hasTimeOverlap(l1, l2) || gap < 10;
  }

  /// Calculate severity of overlap (1-5)
  static int _calculateOverlapSeverity(Lecture l1, Lecture l2) {
    // Calculate overlap duration
    final overlapStart = l1.startTime > l2.startTime ? l1.startTime : l2.startTime;
    final overlapEnd = l1.endTime < l2.endTime ? l1.endTime : l2.endTime;
    final overlapMinutes = overlapEnd - overlapStart;
    
    // Calculate total duration of both lectures
    final totalMinutes = (l1.endTime - l1.startTime) + (l2.endTime - l2.startTime);
    final overlapPercentage = (overlapMinutes / totalMinutes) * 100;
    
    // Severity based on overlap percentage
    if (overlapPercentage >= 80) return 5; // Almost complete overlap
    if (overlapPercentage >= 50) return 4; // Major overlap
    if (overlapPercentage >= 30) return 3; // Moderate overlap
    if (overlapPercentage >= 10) return 2; // Minor overlap
    return 1; // Small overlap
  }

  /// Suggest resolutions for a conflict
  static List<Resolution> suggestResolutions(
    Conflict conflict,
    List<Lecture> allLectures,
  ) {
    final suggestions = <Resolution>[];

    switch (conflict.type) {
      case ConflictType.timeOverlap:
      case ConflictType.sameTime:
        // Suggest moving one lecture
        suggestions.addAll(_suggestTimeChanges(conflict, allLectures));
        break;
      case ConflictType.roomConflict:
        // Suggest changing room or time
        suggestions.addAll(_suggestRoomChanges(conflict, allLectures));
        suggestions.addAll(_suggestTimeChanges(conflict, allLectures));
        break;
      case ConflictType.instructorConflict:
        // Similar to time overlap
        suggestions.addAll(_suggestTimeChanges(conflict, allLectures));
        break;
    }

    // Sort by confidence (highest first)
    suggestions.sort((a, b) => b.confidence.compareTo(a.confidence));

    return suggestions;
  }

  /// Suggest time changes for a conflict
  static List<Resolution> _suggestTimeChanges(
    Conflict conflict,
    List<Lecture> allLectures,
  ) {
    final suggestions = <Resolution>[];
    final l1 = conflict.lecture1;
    final l2 = conflict.lecture2;

    // Find available time slots for l1
    final slots1 = _findAvailableSlots(l1, allLectures, excludeLecture: l2);
    for (final slot in slots1.take(3)) {
      suggestions.add(Resolution(
        conflict: conflict,
        suggestion: 'Move ${l1.subjectName} to ${_formatDayStatic(slot.dayOfWeek)} ${_formatTimeStatic(slot.startTime)}',
        description: 'Move ${l1.subjectName} to avoid conflict',
        confidence: slot.score,
        changes: {
          'lectureId': l1.id,
          'dayOfWeek': slot.dayOfWeek,
          'startTime': slot.startTime,
          'endTime': slot.endTime,
        },
        type: slot.dayOfWeek != l1.dayOfWeek 
            ? ResolutionType.moveDay 
            : ResolutionType.moveTime,
      ));
    }

    // Find available time slots for l2
    final slots2 = _findAvailableSlots(l2, allLectures, excludeLecture: l1);
    for (final slot in slots2.take(3)) {
      suggestions.add(Resolution(
        conflict: conflict,
        suggestion: 'Move ${l2.subjectName} to ${_formatDayStatic(slot.dayOfWeek)} ${_formatTimeStatic(slot.startTime)}',
        description: 'Move ${l2.subjectName} to avoid conflict',
        confidence: slot.score,
        changes: {
          'lectureId': l2.id,
          'dayOfWeek': slot.dayOfWeek,
          'startTime': slot.startTime,
          'endTime': slot.endTime,
        },
        type: slot.dayOfWeek != l2.dayOfWeek 
            ? ResolutionType.moveDay 
            : ResolutionType.moveTime,
      ));
    }

    return suggestions;
  }

  /// Suggest room changes for a conflict
  static List<Resolution> _suggestRoomChanges(
    Conflict conflict,
    List<Lecture> allLectures,
  ) {
    final suggestions = <Resolution>[];
    final l1 = conflict.lecture1;
    final l2 = conflict.lecture2;

    // If rooms are the same, suggest changing one
    if (l1.room == l2.room && l1.room != null) {
      // Suggest removing room from l1 (make it flexible)
      suggestions.add(Resolution(
        conflict: conflict,
        suggestion: 'Remove room assignment for ${l1.subjectName}',
        description: 'Make ${l1.subjectName} room-flexible',
        confidence: 0.6,
        changes: {
          'lectureId': l1.id,
          'room': null,
        },
        type: ResolutionType.changeRoom,
      ));

      // Suggest removing room from l2
      suggestions.add(Resolution(
        conflict: conflict,
        suggestion: 'Remove room assignment for ${l2.subjectName}',
        description: 'Make ${l2.subjectName} room-flexible',
        confidence: 0.6,
        changes: {
          'lectureId': l2.id,
          'room': null,
        },
        type: ResolutionType.changeRoom,
      ));
    }

    return suggestions;
  }

  /// Find available time slots for a lecture
  static List<AvailableSlot> _findAvailableSlots(
    Lecture lecture,
    List<Lecture> allLectures, {
    Lecture? excludeLecture,
  }) {
    final slots = <AvailableSlot>[];
    final duration = lecture.endTime - lecture.startTime;

    // Define time range (8 AM to 9 PM)
    const startHour = 8;
    const endHour = 21;
    const slotInterval = 30; // 30-minute intervals

    // Check each day
    for (int day = 1; day <= 7; day++) {
      // Check each time slot
      for (int hour = startHour; hour < endHour; hour++) {
        for (int minute = 0; minute < 60; minute += slotInterval) {
          final slotStart = hour * 60 + minute;
          final slotEnd = slotStart + duration;

          // Skip if slot goes beyond end hour
          if (slotEnd > endHour * 60) continue;

          // Check if this slot conflicts with any existing lecture
          bool hasConflict = false;
          for (final existing in allLectures) {
            if (existing.id == excludeLecture?.id) continue;
            if (existing.dayOfWeek != day) continue;

            // Check overlap
            if (slotStart < existing.endTime && slotEnd > existing.startTime) {
              hasConflict = true;
              break;
            }
          }

          if (!hasConflict) {
            // Calculate score for this slot
            final score = _calculateSlotScore(day, slotStart, lecture);
            slots.add(AvailableSlot(
              dayOfWeek: day,
              startTime: slotStart,
              endTime: slotEnd,
              score: score,
            ));
          }
        }
      }
    }

    // Sort by score (best first)
    slots.sort((a, b) => b.score.compareTo(a.score));

    return slots;
  }

  /// Calculate quality score for a time slot (0.0 to 1.0)
  static double _calculateSlotScore(int day, int startTime, Lecture original) {
    double score = 0.0;

    // Prefer same day (0.3 points)
    if (day == original.dayOfWeek) {
      score += 0.3;
    }

    // Prefer similar time (0.3 points)
    final timeDiff = (startTime - original.startTime).abs();
    if (timeDiff == 0) {
      score += 0.3; // Same time, different day
    } else if (timeDiff <= 60) {
      score += 0.2; // Within 1 hour
    } else if (timeDiff <= 120) {
      score += 0.1; // Within 2 hours
    }

    // Prefer optimal study times (0.2 points)
    final hour = startTime ~/ 60;
    if (hour >= 9 && hour < 12) {
      score += 0.2; // Morning (9 AM - 12 PM)
    } else if (hour >= 14 && hour < 17) {
      score += 0.2; // Afternoon (2 PM - 5 PM)
    } else if (hour >= 19 && hour < 21) {
      score += 0.1; // Evening (7 PM - 9 PM)
    }

    // Prefer weekdays (0.2 points)
    if (day >= 1 && day <= 5) {
      score += 0.2;
    }

    return score.clamp(0.0, 1.0);
  }

  /// Validate entire schedule
  static ScheduleValidation validateSchedule(List<Lecture> lectures) {
    final conflicts = detectConflicts(lectures);
    final warnings = <String>[];

    // Calculate score
    double score = 100.0;
    
    if (conflicts.isNotEmpty) {
      // Deduct points for conflicts
      for (final conflict in conflicts) {
        score -= (conflict.severity * 10); // 10-50 points per conflict
      }
      
      // Add warnings
      final timeConflicts = conflicts.where((c) => 
          c.type == ConflictType.timeOverlap || 
          c.type == ConflictType.sameTime).length;
      if (timeConflicts > 0) {
        warnings.add('$timeConflicts time conflict(s) detected');
      }

      final roomConflicts = conflicts.where((c) => 
          c.type == ConflictType.roomConflict).length;
      if (roomConflicts > 0) {
        warnings.add('$roomConflicts room conflict(s) detected');
      }
    }

    // Check for other issues
    final workload = _calculateWorkload(lectures);
    if (workload['maxDay'] > 480) { // More than 8 hours
      warnings.add('Heavy day detected: ${workload['maxDayMinutes']} minutes');
      score -= 5;
    }

    score = score.clamp(0.0, 100.0);

    return ScheduleValidation(
      hasConflicts: conflicts.isNotEmpty,
      conflictCount: conflicts.length,
      warnings: warnings,
      score: score,
      conflicts: conflicts,
    );
  }

  /// Calculate workload distribution
  static Map<String, dynamic> _calculateWorkload(List<Lecture> lectures) {
    final dailyWorkload = <int, int>{};
    
    for (final lecture in lectures) {
      final duration = lecture.endTime - lecture.startTime;
      dailyWorkload[lecture.dayOfWeek] = 
          (dailyWorkload[lecture.dayOfWeek] ?? 0) + duration;
    }

    if (dailyWorkload.isEmpty) {
      return {'maxDay': 0, 'maxDayMinutes': 0};
    }

    final maxEntry = dailyWorkload.entries.reduce(
      (a, b) => a.value > b.value ? a : b
    );

    return {
      'maxDay': maxEntry.key,
      'maxDayMinutes': maxEntry.value,
    };
  }

  static String _formatDayStatic(int dayOfWeek) {
    const days = ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[dayOfWeek];
  }

  static String _formatTimeStatic(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final isPm = hour >= 12;
    final hour12 = (hour % 12 == 0) ? 12 : (hour % 12);
    return '$hour12:${minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';
  }
}

/// Represents an available time slot
class AvailableSlot {
  final int dayOfWeek;
  final int startTime;
  final int endTime;
  final double score; // Quality score 0.0-1.0

  AvailableSlot({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.score,
  });
}
