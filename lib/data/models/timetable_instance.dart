import 'package:isar/isar.dart';

part 'timetable_instance.g.dart';

/// ISAR model for TimetableInstance entity
/// Represents a saved timetable with its metadata and source file information
/// One TimetableInstance can have many Lectures
@collection
class TimetableInstance {
  /// Auto-incrementing ID
  Id id = Isar.autoIncrement;

  /// User-friendly name for this timetable (e.g., "Fall 2024", "Semester 1")
  /// Indexed for efficient searching
  @Index()
  late String name;

  /// Source file path (if created from file upload)
  String? sourceFilePath;

  /// Source file name (for display)
  String? sourceFileName;

  /// Whether this timetable is currently active (only one can be active)
  /// Indexed for efficient queries to get active timetable
  @Index()
  bool isActive = false;

  /// Status of the timetable
  @Enumerated(EnumType.name)
  late TimetableStatus status;

  /// Number of lectures in this timetable (denormalized for quick access)
  int lectureCount = 0;

  /// Timestamp when the timetable was created
  @Index()
  DateTime createdAt = DateTime.now();

  /// Timestamp when the timetable was last updated
  DateTime updatedAt = DateTime.now();

  /// Timestamp when lectures were last saved to this timetable
  DateTime? lastSavedAt;

  TimetableInstance();

  /// Create a TimetableInstance with required fields
  factory TimetableInstance.create({
    required String name,
    String? sourceFilePath,
    String? sourceFileName,
    bool isActive = false,
    TimetableStatus status = TimetableStatus.active,
  }) {
    return TimetableInstance()
      ..name = name
      ..sourceFilePath = sourceFilePath
      ..sourceFileName = sourceFileName
      ..isActive = isActive
      ..status = status
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  /// Update the timetable instance
  void update({
    String? name,
    bool? isActive,
    TimetableStatus? status,
    int? lectureCount,
  }) {
    if (name != null) this.name = name;
    if (isActive != null) this.isActive = isActive;
    if (status != null) this.status = status;
    if (lectureCount != null) this.lectureCount = lectureCount;
    updatedAt = DateTime.now();
    if (lectureCount != null && lectureCount > 0) {
      lastSavedAt = DateTime.now();
    }
  }

  /// Convert to Map for easy usage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'sourceFilePath': sourceFilePath,
      'sourceFileName': sourceFileName,
      'isActive': isActive,
      'status': status.toString(),
      'lectureCount': lectureCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'lastSavedAt': lastSavedAt?.toIso8601String(),
    };
  }
}

/// Status of a timetable instance
enum TimetableStatus {
  /// Active timetable (currently in use)
  active,

  /// Archived timetable (saved but not active)
  archived,

  /// Draft timetable (not yet saved)
  draft,
}
