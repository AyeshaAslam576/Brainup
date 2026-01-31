import 'package:isar/isar.dart';
import 'subject.dart';

part 'task.g.dart';

/// ISAR model for Task entity
/// This model represents a task in the EduMate app
/// Supports offline-first usage with isSynced flag
@collection
class Task {
  /// Auto-incrementing ID
  Id id = Isar.autoIncrement;

  /// Task title (required)
  late String title;

  /// Optional task description/notes
  String? description;

  /// Foreign key to Subject - links this task to a subject
  /// Indexed for efficient lookups when querying tasks by subject
  @Index()
  late int subjectId;

  /// Denormalized subject name for fast UI access without joins
  /// This avoids the need to query Subject table for display
  late String subjectName;

  /// Type of task: assignment, quiz, project, or homework
  @Enumerated(EnumType.name)
  late TaskType type;

  /// Task priority (low, medium, high)
  @Enumerated(EnumType.name)
  late TaskPriority priority;

  /// Due date for the task
  /// Indexed for efficient queries filtering by due date
  @Index()
  late DateTime dueDate;

  /// Estimated time to complete the task in minutes (optional)
  int? estimatedMinutes;

  /// Whether the task is completed
  /// Indexed for efficient queries filtering by completion status
  @Index()
  bool isCompleted = false;

  /// Whether the task has been synced with remote server
  /// Used for offline-first synchronization
  bool isSynced = false;

  /// Timestamp when the task was created
  DateTime createdAt = DateTime.now();

  /// Timestamp when the task was last updated
  DateTime updatedAt = DateTime.now();

  /// ISAR link back to Subject (backlink for one-to-many relationship)
  /// This creates the reverse relationship from Subject.tasks
  final subject = IsarLink<Subject>();

  Task();

  /// Create a Task with required fields
  factory Task.create({
    required String title,
    String? description,
    required int subjectId,
    required String subjectName,
    TaskType type = TaskType.assignment,
    TaskPriority priority = TaskPriority.medium,
    required DateTime dueDate,
    int? estimatedMinutes,
    bool isCompleted = false,
    bool isSynced = false,
  }) {
    final now = DateTime.now();
    return Task()
      ..title = title
      ..description = description
      ..subjectId = subjectId
      ..subjectName = subjectName
      ..type = type
      ..priority = priority
      ..dueDate = dueDate
      ..estimatedMinutes = estimatedMinutes
      ..isCompleted = isCompleted
      ..isSynced = isSynced
      ..createdAt = now
      ..updatedAt = now;
  }

  /// Convert to a Map for easy usage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'type': type.name,
      'priority': priority.name,
      'dueDate': dueDate.toIso8601String(),
      'estimatedMinutes': estimatedMinutes,
      'isCompleted': isCompleted,
      'isSynced': isSynced,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Create Task from Map
  factory Task.fromMap(Map<String, dynamic> map) {
    return Task()
      ..id = map['id'] as Id? ?? Isar.autoIncrement
      ..title = map['title'] as String
      ..description = map['description'] as String?
      ..subjectId = map['subjectId'] as int
      ..subjectName = map['subjectName'] as String
      ..type = TaskType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TaskType.assignment,
      )
      ..priority = TaskPriority.values.firstWhere(
        (e) => e.name == map['priority'],
        orElse: () => TaskPriority.medium,
      )
      ..dueDate = DateTime.parse(map['dueDate'] as String)
      ..estimatedMinutes = map['estimatedMinutes'] as int?
      ..isCompleted = map['isCompleted'] as bool? ?? false
      ..isSynced = map['isSynced'] as bool? ?? false
      ..createdAt = DateTime.parse(map['createdAt'] as String)
      ..updatedAt = DateTime.parse(map['updatedAt'] as String);
  }

  @override
  String toString() {
    return 'Task(id: $id, title: $title, subjectId: $subjectId, subjectName: $subjectName, '
        'type: $type, priority: $priority, dueDate: $dueDate, '
        'estimatedMinutes: $estimatedMinutes, isCompleted: $isCompleted, isSynced: $isSynced)';
  }
}

/// Task type enumeration
enum TaskType {
  assignment,
  quiz,
  project,
  homework;

  String get label {
    switch (this) {
      case TaskType.assignment:
        return 'Assignment';
      case TaskType.quiz:
        return 'Quiz';
      case TaskType.project:
        return 'Project';
      case TaskType.homework:
        return 'Homework';
    }
  }
}

/// Task priority enumeration
enum TaskPriority {
  low,
  medium,
  high;

  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
    }
  }

  int get value {
    switch (this) {
      case TaskPriority.low:
        return 1;
      case TaskPriority.medium:
        return 2;
      case TaskPriority.high:
        return 3;
    }
  }
}

