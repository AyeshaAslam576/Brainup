import 'package:isar/isar.dart';
import 'lecture.dart';
import 'task.dart';

part 'subject.g.dart';

/// ISAR model for Subject entity
/// Subjects represent courses/subjects in the EduMate app
/// Subjects are auto-created from timetable entries and can have multiple tasks and lectures
@collection
class Subject {
  /// Auto-incrementing ID
  Id id = Isar.autoIncrement;

  /// Subject code (e.g., "MATH101", "ENG201") - optional
  /// Indexed for efficient lookups when auto-creating from timetable entries
  @Index()
  String? subjectCode;

  /// Subject name (e.g., "Mathematics", "English Literature")
  /// Indexed for efficient searching and filtering
  @Index()
  late String name;

  /// Color hex code for UI display (e.g., "#FF5733") - optional
  String? colorHex;

  /// Timestamp when the subject was created
  DateTime createdAt = DateTime.now();

  /// ISAR link to Lectures (one-to-many relationship)
  /// One Subject can have many Lectures
  final lectures = IsarLinks<Lecture>();

  /// ISAR link to Tasks (one-to-many relationship)
  /// One Subject can have many Tasks
  final tasks = IsarLinks<Task>();

  Subject();

  /// Create a Subject with required fields
  factory Subject.create({
    required String name,
    String? subjectCode,
    String? colorHex,
  }) {
    return Subject()
      ..name = name
      ..subjectCode = subjectCode
      ..colorHex = colorHex
      ..createdAt = DateTime.now();
  }

  /// Convert to a Map for easy usage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subjectCode': subjectCode,
      'name': name,
      'colorHex': colorHex,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create Subject from Map
  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject()
      ..id = map['id'] as Id? ?? Isar.autoIncrement
      ..subjectCode = map['subjectCode'] as String?
      ..name = map['name'] as String
      ..colorHex = map['colorHex'] as String?
      ..createdAt = DateTime.parse(map['createdAt'] as String);
  }

  @override
  String toString() {
    return 'Subject(id: $id, name: $name, subjectCode: $subjectCode, colorHex: $colorHex)';
  }
}

