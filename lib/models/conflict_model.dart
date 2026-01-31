import '../data/models/lecture.dart';

/// Represents a conflict between two lectures
class Conflict {
  final Lecture lecture1;
  final Lecture lecture2;
  final ConflictType type;
  final String description;
  final int severity; // 1-5, where 5 is most severe
  final DateTime detectedAt;

  Conflict({
    required this.lecture1,
    required this.lecture2,
    required this.type,
    required this.description,
    required this.severity,
    DateTime? detectedAt,
  }) : detectedAt = detectedAt ?? DateTime.now();

  /// Get conflict title
  String get title {
    switch (type) {
      case ConflictType.timeOverlap:
        return 'Time Overlap';
      case ConflictType.roomConflict:
        return 'Room Conflict';
      case ConflictType.sameTime:
        return 'Same Time Slot';
      case ConflictType.instructorConflict:
        return 'Instructor Conflict';
    }
  }

  /// Get formatted conflict details
  String get details {
    final dayName = _getDayName(lecture1.dayOfWeek);
    final time1 = _formatTime(lecture1.startTime);
    final time2 = _formatTime(lecture2.startTime);
    
    switch (type) {
      case ConflictType.timeOverlap:
        return '$dayName: ${lecture1.subjectName} ($time1) overlaps with ${lecture2.subjectName} ($time2)';
      case ConflictType.roomConflict:
        return '$dayName: Both lectures in ${lecture1.room} at $time1';
      case ConflictType.sameTime:
        return '$dayName: Both lectures at $time1';
      case ConflictType.instructorConflict:
        return '$dayName: Same instructor at $time1';
    }
  }

  String _getDayName(int dayOfWeek) {
    const days = ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[dayOfWeek];
  }

  String _formatTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final isPm = hour >= 12;
    final hour12 = (hour % 12 == 0) ? 12 : (hour % 12);
    return '$hour12:${minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';
  }
}

/// Type of conflict
enum ConflictType {
  /// Two lectures overlap in time
  timeOverlap,
  
  /// Two lectures use same room at same time
  roomConflict,
  
  /// Two lectures at exactly same time
  sameTime,
  
  /// Same instructor teaching two classes (if tracked)
  instructorConflict,
}

/// Represents a suggested resolution for a conflict
class Resolution {
  final Conflict conflict;
  final String suggestion;
  final String description;
  final double confidence; // 0.0 to 1.0
  final Map<String, dynamic> changes; // What needs to change
  final ResolutionType type;

  Resolution({
    required this.conflict,
    required this.suggestion,
    required this.description,
    required this.confidence,
    required this.changes,
    required this.type,
  });
}

/// Type of resolution
enum ResolutionType {
  /// Move one lecture to different time
  moveTime,
  
  /// Change room for one lecture
  changeRoom,
  
  /// Move to different day
  moveDay,
  
  /// Delete one of the conflicting lectures
  delete,
}

/// Schedule validation result
class ScheduleValidation {
  final bool hasConflicts;
  final int conflictCount;
  final List<String> warnings;
  final double score; // 0-100
  final List<Conflict> conflicts;

  ScheduleValidation({
    required this.hasConflicts,
    required this.conflictCount,
    required this.warnings,
    required this.score,
    required this.conflicts,
  });

  /// Get score description
  String get scoreDescription {
    if (score >= 90) return 'Excellent';
    if (score >= 75) return 'Good';
    if (score >= 60) return 'Fair';
    if (score >= 40) return 'Poor';
    return 'Critical Issues';
  }
}
