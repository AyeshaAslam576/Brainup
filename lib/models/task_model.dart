class TaskModel {
  final String id;
  final String title;
  final String subject;
  final DateTime dueDate;
  final TaskPriority priority;
  final bool isCompleted;
  final String? description;

  TaskModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.dueDate,
    this.priority = TaskPriority.medium,
    this.isCompleted = false,
    this.description,
  });

  TaskModel copyWith({
    String? id,
    String? title,
    String? subject,
    DateTime? dueDate,
    TaskPriority? priority,
    bool? isCompleted,
    String? description,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      description: description ?? this.description,
    );
  }
}

enum TaskPriority {
  low,
  medium,
  high,
  urgent,
}

extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.urgent:
        return 'Urgent';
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
      case TaskPriority.urgent:
        return 4;
    }
  }
}






