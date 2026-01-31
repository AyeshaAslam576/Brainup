import 'package:isar/isar.dart';
import 'subject.dart';

part 'lecture.g.dart';

/// ISAR model for Lecture (Timetable) entity
/// Represents a scheduled lecture or lab session in the timetable
/// One Subject can have many Lectures
@collection
class Lecture {
  /// Auto-incrementing ID
  Id id = Isar.autoIncrement;

  /// Foreign key to Subject - links this lecture to a subject
  /// Indexed for efficient lookups when querying lectures by subject
  @Index()
  late int subjectId;

  /// Denormalized subject name for fast UI access without joins
  /// This avoids the need to query Subject table for display
  @Index()
  late String subjectName;

  /// Day of week (1 = Monday, 7 = Sunday)
  /// Indexed for efficient queries filtering by day
  @Index()
  late int dayOfWeek;

  /// Start time in minutes since midnight (0-1439)
  /// Using minutes for efficient time comparisons and queries
  /// Indexed for efficient time-based queries
  /// Composite index with dayOfWeek for optimized "today's lectures" and "upcoming lectures" queries
  @Index(composite: [CompositeIndex('dayOfWeek')])
  late int startTime;

  /// End time in minutes since midnight (0-1439)
  late int endTime;

  /// Room/location where the lecture takes place (optional)
  String? room;

  /// Type of session: lecture or lab
  @Enumerated(EnumType.name)
  late LectureType type;

  /// Whether notifications are enabled for this lecture
  bool notificationsEnabled = true;

  /// Foreign key to TimetableInstance - links this lecture to a timetable instance
  /// Indexed for efficient lookups when querying lectures by timetable
  @Index()
  int? timetableInstanceId;

  /// Timestamp when the lecture was created
  DateTime createdAt = DateTime.now();

  /// Timestamp when the lecture was last updated
  DateTime updatedAt = DateTime.now();

  /// ISAR link back to Subject (backlink for one-to-many relationship)
  /// This creates the reverse relationship from Subject.lectures
  final subject = IsarLink<Subject>();

  Lecture();

  /// Create a Lecture with required fields
  factory Lecture.create({
    required int subjectId,
    required String subjectName,
    required int dayOfWeek,
    required int startTime,
    required int endTime,
    String? room,
    LectureType type = LectureType.lecture,
    bool notificationsEnabled = true,
    int? timetableInstanceId,
  }) {
    final now = DateTime.now();
    return Lecture()
      ..subjectId = subjectId
      ..subjectName = subjectName
      ..dayOfWeek = dayOfWeek
      ..startTime = startTime
      ..endTime = endTime
      ..room = room
      ..type = type
      ..notificationsEnabled = notificationsEnabled
      ..timetableInstanceId = timetableInstanceId
      ..createdAt = now
      ..updatedAt = now;
  }

  /// Convert to a Map for easy usage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'dayOfWeek': dayOfWeek,
      'startTime': startTime,
      'endTime': endTime,
      'room': room,
      'type': type.name,
      'notificationsEnabled': notificationsEnabled,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create Lecture from Map
  factory Lecture.fromMap(Map<String, dynamic> map) {
    return Lecture()
      ..id = map['id'] as Id? ?? Isar.autoIncrement
      ..subjectId = map['subjectId'] as int
      ..subjectName = map['subjectName'] as String
      ..dayOfWeek = map['dayOfWeek'] as int
      ..startTime = map['startTime'] as int
      ..endTime = map['endTime'] as int
      ..room = map['room'] as String?
      ..type = LectureType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => LectureType.lecture,
      )
      ..notificationsEnabled = map['notificationsEnabled'] as bool? ?? true
      ..createdAt = DateTime.parse(map['createdAt'] as String)
      ..updatedAt = DateTime.parse(map['updatedAt'] as String);
  }

  @override
  String toString() {
    return 'Lecture(id: $id, subjectId: $subjectId, subjectName: $subjectName, '
        'dayOfWeek: $dayOfWeek, startTime: $startTime, endTime: $endTime, '
        'room: $room, type: $type, notificationsEnabled: $notificationsEnabled)';
  }
}

/// Lecture type enumeration
enum LectureType {
  lecture,
  lab;

  String get label {
    switch (this) {
      case LectureType.lecture:
        return 'Lecture';
      case LectureType.lab:
        return 'Lab';
    }
  }
}

